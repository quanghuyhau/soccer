import '../../../../core/realtime/realtime_connection_state.dart';
import '../../domain/entities/ticker_entity.dart';
import '../models/binance_mini_ticker_model.dart';

abstract interface class BinanceTickerRemoteDataSource {
  Stream<RealtimeConnectionState> get connectionStates;
  RealtimeConnectionState get currentConnectionState;
  Stream<BinanceStreamEvent> get eventStream;
  Stream<RealtimeEventLog> get eventLogs;

  Future<void> connect(List<String> symbols);
  void subscribe(List<String> symbols);
  void unsubscribe(List<String> symbols);
  Future<void> disconnect();
  Future<void> dispose();
}
