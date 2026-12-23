import 'package:injectable/injectable.dart';

import '../../../../core/realtime/realtime_connection_state.dart';
import '../../domain/entities/metal_quote_entity.dart';
import '../../domain/repositories/gold_silver_repository.dart';
import '../datasources/gold_silver_remote_datasource.dart';
import '../models/paxg_ticker_model.dart';

@LazySingleton(as: GoldSilverRepository)
class GoldSilverRepositoryImpl implements GoldSilverRepository {
  GoldSilverRepositoryImpl(this._remoteDataSource);

  // Hệ số quy đổi chuẩn: 1 chỉ = 3.75g = 0.120565 troy ounce (1 lượng = 10 chỉ).
  static const double _ozPerChi = 0.120565;
  static const double _usdToVnd = 25450;
  static const double _goldSilverRatio = 84.0;

  final GoldSilverRemoteDataSource _remoteDataSource;

  double? _lastClosePrice;
  double? _openPrice;
  double? _bestBid;
  double? _bestAsk;

  @override
  Stream<RealtimeConnectionState> get connectionStates =>
      _remoteDataSource.connectionStates;

  @override
  RealtimeConnectionState get currentConnectionState =>
      _remoteDataSource.currentConnectionState;

  // Gộp 2 kênh miniTicker + depth5 rồi quy đổi ra 5 dòng Vàng & Bạc.
  @override
  Stream<List<MetalQuoteEntity>> get quotesStream =>
      _remoteDataSource.eventStream.asyncExpand((event) async* {
        MetalPriceDirection direction = MetalPriceDirection.unchanged;
        var updatedAt = DateTime.now();

        switch (event) {
          case PaxgTickerModel():
            if (_lastClosePrice != null) {
              if (event.closePrice > _lastClosePrice!) {
                direction = MetalPriceDirection.up;
              } else if (event.closePrice < _lastClosePrice!) {
                direction = MetalPriceDirection.down;
              }
            }
            _lastClosePrice = event.closePrice;
            _openPrice = event.openPrice;
            updatedAt = DateTime.fromMillisecondsSinceEpoch(event.eventTimeMs);
          case PaxgDepthModel():
            _bestBid = event.bestBid;
            _bestAsk = event.bestAsk;
        }

        final close = _lastClosePrice;
        final open = _openPrice;
        if (close == null || open == null) return;

        yield _buildQuotes(
          closePrice: close,
          openPrice: open,
          spotBid: _bestBid ?? close,
          spotAsk: _bestAsk ?? close,
          direction: direction,
          updatedAt: updatedAt,
        );
      });

  List<MetalQuoteEntity> _buildQuotes({
    required double closePrice,
    required double openPrice,
    required double spotBid,
    required double spotAsk,
    required MetalPriceDirection direction,
    required DateTime updatedAt,
  }) {
    final changePct =
    openPrice == 0 ? 0.0 : ((closePrice - openPrice) / openPrice) * 100;

    // Quy đổi trực tiếp sang VNĐ / 1 chỉ (3.75 gam).
    final spotGoldBidVnd = spotBid * _ozPerChi * _usdToVnd;
    final spotGoldAskVnd = spotAsk * _ozPerChi * _usdToVnd;
    final baseGoldVndPerChi = closePrice * _ozPerChi * _usdToVnd;

    // Vàng Miếng SJC (VNĐ / chỉ)
    final sjcBid = baseGoldVndPerChi + 240000;
    final sjcAsk = sjcBid + 200000;

    // Vàng Nhẫn Tròn 9999 (VNĐ / chỉ)
    final ringBid = baseGoldVndPerChi + 60000;
    final ringAsk = ringBid + 120000;

    // Bạc Thế Giới & Bạc Miếng 999 (VNĐ / chỉ)
    final silverSpotBidVnd = (spotBid / _goldSilverRatio) * _ozPerChi * _usdToVnd;
    final silverSpotAskVnd =
        ((spotAsk / _goldSilverRatio) + 0.08) * _ozPerChi * _usdToVnd;
    final silverPieceBid = silverSpotBidVnd;
    final silverPieceAsk = silverPieceBid + 6000;

    return [
      MetalQuoteEntity(
        code: 'XAU',
        name: 'Vàng Thế Giới',
        unit: 'VNĐ / chỉ',
        bid: spotGoldBidVnd,
        ask: spotGoldAskVnd,
        changePercent: changePct,
        direction: direction,
        isGold: true,
        updatedAt: updatedAt,
      ),
      MetalQuoteEntity(
        code: 'SJC',
        name: 'Vàng Miếng SJC',
        unit: 'VNĐ / chỉ',
        bid: sjcBid,
        ask: sjcAsk,
        changePercent: changePct,
        direction: direction,
        isGold: true,
        updatedAt: updatedAt,
      ),
      MetalQuoteEntity(
        code: '9999',
        name: 'Vàng Nhẫn 9999',
        unit: 'VNĐ / chỉ',
        bid: ringBid,
        ask: ringAsk,
        changePercent: changePct,
        direction: direction,
        isGold: true,
        updatedAt: updatedAt,
      ),
      MetalQuoteEntity(
        code: 'XAG',
        name: 'Bạc Thế Giới',
        unit: 'VNĐ / chỉ',
        bid: silverSpotBidVnd,
        ask: silverSpotAskVnd,
        changePercent: changePct,
        direction: direction,
        isGold: false,
        updatedAt: updatedAt,
      ),
      MetalQuoteEntity(
        code: 'AG99',
        name: 'Bạc Miếng 999',
        unit: 'VNĐ / chỉ',
        bid: silverPieceBid,
        ask: silverPieceAsk,
        changePercent: changePct,
        direction: direction,
        isGold: false,
        updatedAt: updatedAt,
      ),
    ];
  }

  @override
  Future<void> connect() => _remoteDataSource.connect();

  @override
  Future<void> disconnect() => _remoteDataSource.disconnect();

  // Kết thúc phiên (Logout / 401): xóa sạch cache giá trong RAM và cắt socket.
  @override
  Future<void> reset() async {
    _lastClosePrice = null;
    _openPrice = null;
    _bestBid = null;
    _bestAsk = null;
    await _remoteDataSource.disconnect();
  }
}