import 'package:injectable/injectable.dart';

import '../../../../core/realtime/realtime_connection_state.dart';
import '../../domain/entities/ticker_entity.dart';
import '../../domain/repositories/live_ticker_repository.dart';
import '../datasources/binance_ticker_remote_datasource.dart';
import '../models/binance_mini_ticker_model.dart';

// Repository chịu trách nhiệm gộp 2 kênh rời rạc (miniTicker và depth5)
// thành 1 đối tượng TickerEntity hoàn chỉnh cho mỗi mã coin.
@LazySingleton(as: LiveTickerRepository)
class LiveTickerRepositoryImpl implements LiveTickerRepository {
  LiveTickerRepositoryImpl(this._remoteDataSource);

  final BinanceTickerRemoteDataSource _remoteDataSource;

  // Bộ nhớ đệm giữ trạng thái mới nhất của từng mã (key = 'BTCUSDT')
  // để khi nhận depth5 thì ghép vào giá khớp cũ, và khi nhận miniTicker thì giữ lại bids/asks cũ.
  final Map<String, TickerEntity> _snapshots = <String, TickerEntity>{};

  @override
  Stream<RealtimeConnectionState> get connectionStates =>
      _remoteDataSource.connectionStates;

  @override
  RealtimeConnectionState get currentConnectionState =>
      _remoteDataSource.currentConnectionState;

  @override
  Stream<TickerEntity> get tickerUpdates =>
      _remoteDataSource.eventStream.asyncExpand((event) async* {
        switch (event) {
          case BinanceMiniTickerModel():
            // Cập nhật giá khớp, mở cửa, cao/thấp, khối lượng và hướng tăng/giảm.
            final previous = _snapshots[event.symbol];
            final updated = event.toEntity(previous: previous);
            _snapshots[event.symbol] = updated;
            yield updated;
          case BinanceDepthModel():
            // Cập nhật 3 mức Mua (bids) và 3 mức Bán (asks) vào mã đã có giá khớp.
            final existing = _snapshots[event.symbol];
            if (existing == null) return;
            final updated = existing.copyWith(
              bids: event.bids,
              asks: event.asks,
              updatedAt: DateTime.now(),
              tickVersion: existing.tickVersion + 1,
            );
            _snapshots[event.symbol] = updated;
            yield updated;
        }
      });

  @override
  Stream<RealtimeEventLog> get eventLogs => _remoteDataSource.eventLogs;

  @override
  Future<void> connect(List<String> symbols) =>
      _remoteDataSource.connect(symbols);

  @override
  void subscribe(List<String> symbols) => _remoteDataSource.subscribe(symbols);

  @override
  void unsubscribe(List<String> symbols) {
    for (final s in symbols) {
      _snapshots.remove(s.toUpperCase());
    }
    _remoteDataSource.unsubscribe(symbols);
  }

  @override
  Future<void> disconnect() => _remoteDataSource.disconnect();

  // Được AppDataResetCoordinator gọi khi user Logout hoặc hết phiên (401):
  // xóa toàn bộ cache giá trong RAM và đóng kết nối WebSocket ngay lập tức.
  @override
  Future<void> reset() async {
    _snapshots.clear();
    await _remoteDataSource.disconnect();
  }
}
