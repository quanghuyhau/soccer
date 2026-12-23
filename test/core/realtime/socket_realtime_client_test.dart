import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soccer/core/realtime/realtime_connection_state.dart';
import 'package:soccer/core/realtime/realtime_socket.dart';
import 'package:soccer/core/realtime/socket_realtime_client.dart';

class _FakeRealtimeSocket implements RealtimeSocket {
  final StreamController<dynamic> incoming = StreamController<dynamic>();
  final List<String> sentFrames = [];
  bool isClosed = false;

  @override
  Stream<dynamic> get stream => incoming.stream;

  @override
  void add(String data) {
    sentFrames.add(data);
  }

  @override
  Future<void> close([int? code, String? reason]) async {
    isClosed = true;
    if (!incoming.isClosed) {
      await incoming.close();
    }
  }
}

void main() {
  group('SocketRealtimeClient', () {
    test('rejects insecure ws:// URLs', () async {
      final client = SocketRealtimeClient();
      addTearDown(client.dispose);

      expect(
        () => client.connect(Uri.parse('ws://example.com/ws')),
        throwsArgumentError,
      );
    });

    test('connects, sends JSON, and emits incoming text messages', () async {
      final fakeSocket = _FakeRealtimeSocket();
      final client = SocketRealtimeClient(
        connector: (uri, {pingInterval = Duration.zero, connectTimeout = Duration.zero}) async {
          return fakeSocket;
        },
      );
      addTearDown(client.dispose);

      final received = <String>[];
      final sub = client.messages.listen(received.add);
      addTearDown(sub.cancel);

      await client.connect(Uri.parse('wss://stream.binance.com:9443/ws'));

      expect(client.currentState, RealtimeConnectionState.connected);
      expect(client.sendJson({'method': 'SUBSCRIBE', 'id': 1}), isTrue);
      expect(fakeSocket.sentFrames, ['{"method":"SUBSCRIBE","id":1}']);

      fakeSocket.incoming.add('{"s":"BTCUSDT","c":"95000.0"}');
      await Future<void>.delayed(Duration.zero);

      expect(received, ['{"s":"BTCUSDT","c":"95000.0"}']);
    });

    test('auto-reconnects after unexpected remote close', () async {
      var connectCount = 0;
      late _FakeRealtimeSocket firstSocket;
      late _FakeRealtimeSocket secondSocket;

      final client = SocketRealtimeClient(
        initialReconnectDelay: const Duration(milliseconds: 20),
        maxReconnectDelay: const Duration(milliseconds: 50),
        connector: (uri, {pingInterval = Duration.zero, connectTimeout = Duration.zero}) async {
          connectCount++;
          if (connectCount == 1) {
            firstSocket = _FakeRealtimeSocket();
            return firstSocket;
          }
          secondSocket = _FakeRealtimeSocket();
          return secondSocket;
        },
      );
      addTearDown(client.dispose);

      await client.connect(Uri.parse('wss://stream.binance.com:9443/ws'));
      expect(connectCount, 1);

      // Simulate unexpected network drop from server side.
      await firstSocket.incoming.close();
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(connectCount, 2);
      expect(client.currentState, RealtimeConnectionState.connected);
      expect(secondSocket.isClosed, isFalse);
    });

    test('does not reconnect after manual disconnect', () async {
      var connectCount = 0;
      final client = SocketRealtimeClient(
        initialReconnectDelay: const Duration(milliseconds: 20),
        connector: (uri, {pingInterval = Duration.zero, connectTimeout = Duration.zero}) async {
          connectCount++;
          return _FakeRealtimeSocket();
        },
      );
      addTearDown(client.dispose);

      await client.connect(Uri.parse('wss://stream.binance.com:9443/ws'));
      await client.disconnect();
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(connectCount, 1);
      expect(client.currentState, RealtimeConnectionState.disconnected);
    });
  });
}
