import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soccer/core/realtime/realtime_connection_state.dart';
import 'package:soccer/features/live_ticker/data/models/binance_mini_ticker_model.dart';
import 'package:soccer/features/live_ticker/domain/entities/ticker_entity.dart';
import 'package:soccer/features/live_ticker/domain/repositories/live_ticker_repository.dart';
import 'package:soccer/features/live_ticker/presentation/cubit/live_ticker_cubit.dart';
import 'package:soccer/features/live_ticker/presentation/cubit/live_ticker_state.dart';

class _FakeLiveTickerRepository implements LiveTickerRepository {
  final stateController =
      StreamController<RealtimeConnectionState>.broadcast();
  final tickerController = StreamController<TickerEntity>.broadcast();
  final logController = StreamController<RealtimeEventLog>.broadcast();

  RealtimeConnectionState state = RealtimeConnectionState.disconnected;
  final List<List<String>> connectCalls = [];
  final List<List<String>> subscribeCalls = [];
  final List<List<String>> unsubscribeCalls = [];
  int disconnectCount = 0;
  int resetCount = 0;

  @override
  Stream<RealtimeConnectionState> get connectionStates =>
      stateController.stream;

  @override
  RealtimeConnectionState get currentConnectionState => state;

  @override
  Stream<TickerEntity> get tickerUpdates => tickerController.stream;

  @override
  Stream<RealtimeEventLog> get eventLogs => logController.stream;

  @override
  Future<void> connect(List<String> symbols) async {
    connectCalls.add(List.of(symbols));
    state = RealtimeConnectionState.connected;
    stateController.add(state);
  }

  @override
  void subscribe(List<String> symbols) {
    subscribeCalls.add(List.of(symbols));
  }

  @override
  void unsubscribe(List<String> symbols) {
    unsubscribeCalls.add(List.of(symbols));
  }

  @override
  Future<void> disconnect() async {
    disconnectCount++;
    state = RealtimeConnectionState.disconnected;
    stateController.add(state);
  }

  @override
  Future<void> reset() async {
    resetCount++;
    await disconnect();
  }

  Future<void> dispose() async {
    await stateController.close();
    await tickerController.close();
    await logController.close();
  }
}

void main() {
  group('BinanceDepthModel', () {
    test('parses top 3 bids and asks from Binance depth5 payload', () {
      final model = BinanceDepthModel.tryFromJson('btcusdt', {
        'lastUpdateId': 160,
        'bids': [
          ['95100.0', '1.25'],
          ['95099.5', '0.80'],
          ['95099.0', '2.10'],
          ['95098.0', '5.00'],
        ],
        'asks': [
          ['95100.5', '0.95'],
          ['95101.0', '1.40'],
          ['95102.0', '3.00'],
        ],
      });

      expect(model, isNotNull);
      expect(model!.symbol, 'BTCUSDT');
      expect(model.bids.length, 3);
      expect(model.bids.first.price, 95100.0);
      expect(model.asks.length, 3);
      expect(model.asks.first.quantity, 0.95);
    });
  });

  group('LiveTickerCubit', () {
    late _FakeLiveTickerRepository repository;
    late LiveTickerCubit cubit;

    setUp(() {
      repository = _FakeLiveTickerRepository();
      cubit = LiveTickerCubit.withFlushInterval(
        repository,
        flushInterval: const Duration(milliseconds: 25),
      );
    });

    tearDown(() async {
      await cubit.close();
      await repository.dispose();
    });

    test('batches rapid incoming ticks into a single UI emit per interval',
        () async {
      await cubit.start();
      await Future<void>.delayed(Duration.zero);

      final emittedStates = <LiveTickerState>[];
      final sub = cubit.stream.listen(emittedStates.add);
      addTearDown(sub.cancel);

      // Push 5 rapid updates within the same 25ms throttle window.
      for (var i = 1; i <= 5; i++) {
        repository.tickerController.add(
          TickerEntity(
            symbol: 'BTCUSDT',
            price: 95000.0 + i * 10,
            openPrice: 94000.0,
            highPrice: 96000.0,
            lowPrice: 93500.0,
            volume: 1000.0,
            priceDirection: PriceDirection.up,
            updatedAt: DateTime(2026, 12, 22),
          ),
        );
      }

      // Immediately after pushing, UI has not been spammed yet.
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(emittedStates.length, 0);

      // After one flush interval, all 5 ticks are merged into 1 single state emit.
      await Future<void>.delayed(const Duration(milliseconds: 35));
      expect(emittedStates.length, 1);
      expect(cubit.state.totalMessagesReceived, 5);
      expect(cubit.state.tickers['BTCUSDT']?.price, 95050.0);
      expect(cubit.state.advancersCount, 1);
    });

    test('selectBoard switches active board and resubscribes', () async {
      await cubit.start();
      await Future<void>.delayed(Duration.zero);

      await cubit.selectBoard(MarketBoardTab.defi);
      expect(cubit.state.activeBoard, MarketBoardTab.defi);
      expect(repository.connectCalls.last, MarketBoardTab.defi.symbols);
    });

    test('changeSort orders tickers by percentage change', () async {
      await cubit.start();
      await Future<void>.delayed(Duration.zero);

      repository.tickerController.add(
        TickerEntity(
          symbol: 'BTCUSDT',
          price: 101.0,
          openPrice: 100.0,
          highPrice: 102.0,
          lowPrice: 99.0,
          volume: 100.0,
          priceDirection: PriceDirection.up,
          updatedAt: DateTime(2026, 12, 22),
        ),
      );
      repository.tickerController.add(
        TickerEntity(
          symbol: 'ETHUSDT',
          price: 105.0,
          openPrice: 100.0,
          highPrice: 106.0,
          lowPrice: 99.0,
          volume: 200.0,
          priceDirection: PriceDirection.up,
          updatedAt: DateTime(2026, 12, 22),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));

      cubit.changeSort(TickerSortOrder.changeDesc);
      expect(
        cubit.state.orderedTickers.map((t) => t.symbol).toList(),
        ['ETHUSDT', 'BTCUSDT'],
      );
    });

    test('toggleSymbol sends UNSUBSCRIBE and SUBSCRIBE dynamically', () async {
      await cubit.start();

      // BTCUSDT is subscribed by default -> toggle removes it.
      cubit.toggleSymbol('BTCUSDT');
      expect(repository.unsubscribeCalls, [
        ['BTCUSDT'],
      ]);
      expect(cubit.state.subscribedSymbols.contains('BTCUSDT'), isFalse);

      // PEPEUSDT is not in top15 default -> toggle subscribes it.
      cubit.toggleSymbol('PEPEUSDT');
      expect(repository.subscribeCalls, [
        ['PEPEUSDT'],
      ]);
      expect(cubit.state.subscribedSymbols.contains('PEPEUSDT'), isTrue);
    });

    test('disconnects on app pause and reconnects on app resume', () async {
      await cubit.start();
      await Future<void>.delayed(Duration.zero);

      await cubit.onAppPaused();
      await Future<void>.delayed(Duration.zero);
      expect(repository.disconnectCount, 1);
      expect(
        cubit.state.connectionState,
        RealtimeConnectionState.disconnected,
      );

      await cubit.onAppResumed();
      await Future<void>.delayed(Duration.zero);
      expect(repository.connectCalls.length, 2);
      expect(cubit.state.connectionState, RealtimeConnectionState.connected);
    });
  });
}
