import '../../../../core/realtime/realtime_connection_state.dart';
import '../models/paxg_ticker_model.dart';

abstract interface class GoldSilverRemoteDataSource {
  Stream<RealtimeConnectionState> get connectionStates;
  RealtimeConnectionState get currentConnectionState;
  Stream<PaxgStreamEvent> get eventStream;

  Future<void> connect();
  Future<void> disconnect();
  Future<void> dispose();
}
