import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/auth/auth_state.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _TestAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => AuthState.authenticated('token', 'tester');
}

/// A WebSocket the test plays the server on: records what the app sends, delivers server
/// messages, and can drop the connection.
class _FakeChannel implements WebSocketChannel {
  final List<Map<String, dynamic>> sent = [];
  // onCancel returns a future of the current zone, so fakeAsync can complete it.
  final StreamController<dynamic> _fromServer = StreamController<dynamic>(onCancel: () async {});
  late final _FakeSink _sink = _FakeSink(this);

  List<Map<String, dynamic>> sentData(String type) => [
    for (final message in sent)
      if (message['type'] == type) Map<String, dynamic>.from(message['data'] as Map),
  ];

  void fromServer(String type, Map<String, dynamic> data) =>
      _fromServer.add(jsonEncode({'type': type, 'data': data}));

  void dropFromServer() => _fromServer.close();

  void failWithError() => _fromServer.addError(Exception('network unreachable'));

  @override
  Stream get stream => _fromServer.stream;

  @override
  WebSocketSink get sink => _sink;

  @override
  Future<void> get ready => Future.value();

  @override
  String? get protocol => null;

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSink implements WebSocketSink {
  _FakeSink(this._channel);

  final _FakeChannel _channel;
  final Completer<void> _done = Completer<void>();

  @override
  void add(dynamic data) => _channel.sent.add(jsonDecode(data as String) as Map<String, dynamic>);

  @override
  Future close([int? closeCode, String? closeReason]) {
    if (!_done.isCompleted) _done.complete();
    return _done.future;
  }

  @override
  Future get done => _done.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Harness {
  final List<_FakeChannel> channels = [];
  // When set, every new connection is dropped right away (the server cannot be reached).
  bool refuseConnections = false;
  late final ProviderContainer container;

  _Harness() {
    container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_TestAuthNotifier.new),
        recordControllerProvider.overrideWith(
          (ref) => RecordController(
            ref,
            connectChannel: (_) {
              final channel = _FakeChannel();
              channels.add(channel);
              if (refuseConnections) channel.dropFromServer();
              return channel;
            },
          ),
        ),
      ],
    );
    container.listen(recordControllerProvider, (_, _) {});
  }

  RecordController get controller => container.read(recordControllerProvider.notifier);
  RecordState get state => container.read(recordControllerProvider);
  _FakeChannel get channel => channels.last;

  void roomStatus({String myId = 'cam', bool iAmMaster = false}) {
    channel.fromServer('roomStatus', {
      'roomId': '123',
      'expectedCameraCount': 2,
      'myMemberId': myId,
      'members': [
        {'id': 'host', 'cameraIndex': null, 'isMaster': !iAmMaster, 'isReady': true},
        {'id': myId, 'cameraIndex': 1, 'isMaster': iAmMaster, 'isReady': false},
      ],
    });
  }

  /// Joins room 123 as camera 2 and lets the server confirm it.
  void joinAsCamera(FakeAsync async) {
    controller.joinRoom('123', 1);
    async.flushMicrotasks();
    roomStatus();
    async.flushMicrotasks();
  }
}

void main() {
  test('joining tells the server which phone this is', () {
    fakeAsync((async) {
      final h = _Harness();
      h.joinAsCamera(async);

      final join = h.channel.sentData('joinRoom').single;
      expect(join['deviceId'], isA<String>());
      expect((join['deviceId'] as String).length, greaterThanOrEqualTo(16));
      h.container.dispose();
    });
  });

  test('sends a heartbeat every 2 seconds and stays connected while the server answers', () {
    fakeAsync((async) {
      final h = _Harness();
      h.joinAsCamera(async);

      for (var i = 0; i < 10; i++) {
        async.elapse(const Duration(seconds: 2));
        h.channel.fromServer('pong', {});
        async.flushMicrotasks();
      }

      expect(h.channel.sentData('ping').length, 10);
      expect(h.channels.length, 1);
      expect(h.state.isReconnecting, isFalse);
      h.container.dispose();
    });
  });

  test('a server that stops answering for 6 seconds counts as a dropped connection', () {
    fakeAsync((async) {
      final h = _Harness();
      h.joinAsCamera(async);

      async.elapse(const Duration(seconds: 5));
      expect(h.state.isReconnecting, isFalse);
      async.elapse(const Duration(seconds: 1));

      expect(h.state.isReconnecting, isTrue);
      expect(h.state.status, RecordStatus.ready);
      expect(h.state.roomId, '123');
      h.container.dispose();
    });
  });

  test('after a drop it rejoins the same room as the same phone and camera', () {
    fakeAsync((async) {
      final h = _Harness();
      h.joinAsCamera(async);
      final deviceId = h.channel.sentData('joinRoom').single['deviceId'];

      h.channel.dropFromServer();
      async.flushMicrotasks();
      expect(h.state.isReconnecting, isTrue);
      expect(h.state.members, isNotEmpty);
      expect(h.state.error, isNull);

      async.elapse(const Duration(seconds: 1));
      expect(h.channels.length, 2);
      expect(h.channel.sentData('joinRoom').single, {
        'roomId': '123',
        'cameraIndex': 1,
        'isMaster': false,
        'deviceId': deviceId,
      });

      h.roomStatus(myId: 'cam-again');
      async.flushMicrotasks();
      expect(h.state.isReconnecting, isFalse);
      expect(h.state.status, RecordStatus.ready);
      expect(h.state.myMemberId, 'cam-again');
      // the new entry on the server starts not ready: this phone tells it again
      expect(h.channel.sentData('updateReady'), [
        {'isReady': false},
      ]);
      h.container.dispose();
    });
  });

  test('a connection error also rejoins instead of leaving the room', () {
    fakeAsync((async) {
      final h = _Harness();
      h.joinAsCamera(async);

      h.channel.failWithError();
      async.flushMicrotasks();
      expect(h.state.isReconnecting, isTrue);
      expect(h.state.roomId, '123');
      expect(h.state.error, isNull);

      async.elapse(const Duration(seconds: 1));
      expect(h.channels.length, 2);
      expect(h.channel.sentData('joinRoom').single['roomId'], '123');
      h.container.dispose();
    });
  });

  test('keeps trying, waiting a little longer each time, up to 5 seconds', () {
    fakeAsync((async) {
      final h = _Harness();
      h.joinAsCamera(async);
      h.refuseConnections = true;
      h.channel.dropFromServer();
      async.flushMicrotasks();

      final attemptsAfter = <int>[];
      for (var second = 1; second <= 25; second++) {
        async.elapse(const Duration(seconds: 1));
        attemptsAfter.add(h.channels.length - 1);
      }

      // attempts after 1, 1+2, 1+2+3, 1+2+3+4, then every 5 seconds
      expect(attemptsAfter[0], 1);
      expect(attemptsAfter[2], 2);
      expect(attemptsAfter[5], 3);
      expect(attemptsAfter[9], 4);
      expect(attemptsAfter[14], 5);
      expect(attemptsAfter[19], 6);
      expect(attemptsAfter[24], 7);
      expect(h.state.isReconnecting, isTrue);
      h.container.dispose();
    });
  });

  test('gives up after 15 minutes and leaves the room with a message', () {
    fakeAsync((async) {
      final h = _Harness();
      h.joinAsCamera(async);
      h.refuseConnections = true;
      h.channel.dropFromServer();
      async.flushMicrotasks();

      async.elapse(const Duration(minutes: 14));
      expect(h.state.isReconnecting, isTrue);
      async.elapse(const Duration(minutes: 2));

      expect(h.state.isReconnecting, isFalse);
      expect(h.state.status, RecordStatus.idle);
      expect(h.state.roomId, isNull);
      expect(h.state.error, isNotNull);
      final attempts = h.channels.length;
      async.elapse(const Duration(minutes: 5));
      expect(h.channels.length, attempts);
      h.container.dispose();
    });
  });

  test('a room that is gone ends the rejoin with its error', () {
    fakeAsync((async) {
      final h = _Harness();
      h.joinAsCamera(async);
      h.channel.dropFromServer();
      async.elapse(const Duration(seconds: 1));

      h.channel.fromServer('error', {'message': '找不到房間: 123'});
      async.flushMicrotasks();
      expect(h.state.isReconnecting, isFalse);
      expect(h.state.status, RecordStatus.idle);
      expect(h.state.error, '找不到房間: 123');

      final attempts = h.channels.length;
      async.elapse(const Duration(seconds: 30));
      expect(h.channels.length, attempts);
      h.container.dispose();
    });
  });

  test('a returning host asks for its role back and follows what the server decides', () {
    fakeAsync((async) {
      final h = _Harness();
      h.controller.createRoom(2);
      async.flushMicrotasks();
      h.roomStatus(myId: 'host-1', iAmMaster: true);
      async.flushMicrotasks();
      expect(h.state.role, RecordRole.master);

      h.channel.dropFromServer();
      async.elapse(const Duration(seconds: 1));
      expect(h.channel.sentData('joinRoom').single['isMaster'], isTrue);

      // another phone took control while the host was away
      h.roomStatus(myId: 'host-2', iAmMaster: false);
      async.flushMicrotasks();
      expect(h.state.role, RecordRole.slave);
      h.container.dispose();
    });
  });

  test('leaving the room or being removed does not rejoin', () {
    fakeAsync((async) {
      final left = _Harness();
      left.joinAsCamera(async);
      left.controller.leaveRoom();
      async.elapse(const Duration(seconds: 30));
      expect(left.channels.length, 1);
      expect(left.state.isReconnecting, isFalse);
      left.container.dispose();

      final kicked = _Harness();
      kicked.joinAsCamera(async);
      kicked.channel.fromServer('kicked', {'message': 'kickedByHost'});
      async.flushMicrotasks();
      kicked.channel.dropFromServer();
      async.elapse(const Duration(seconds: 30));
      expect(kicked.channels.length, 1);
      expect(kicked.state.isReconnecting, isFalse);
      kicked.container.dispose();
    });
  });

  test('a phone that never got into the room gets the error, not a rejoin', () {
    fakeAsync((async) {
      final h = _Harness();
      h.controller.joinRoom('123', 1);
      async.flushMicrotasks();
      h.channel.dropFromServer();
      async.elapse(const Duration(seconds: 30));

      expect(h.channels.length, 1);
      expect(h.state.status, RecordStatus.idle);
      expect(h.state.error, '連線已斷開');
      h.container.dispose();
    });
  });
}
