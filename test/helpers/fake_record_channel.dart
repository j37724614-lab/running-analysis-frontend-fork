import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/auth/auth_state.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _TestAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => AuthState.authenticated('token', 'tester');
}

/// A WebSocket the test plays the server on: records what the app sends, delivers server
/// messages, and can drop the connection.
class FakeRecordChannel implements WebSocketChannel {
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

  final FakeRecordChannel _channel;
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

class RecordHarness {
  final List<FakeRecordChannel> channels = [];
  // When set, every new connection is dropped right away (the server cannot be reached).
  bool refuseConnections = false;
  // What this phone reads as its free storage (null: unknown).
  int? freeStorageBytes;
  late final ProviderContainer container;

  RecordHarness({List<Override> overrides = const []}) {
    container = ProviderContainer(
      overrides: [
        ...overrides,
        authProvider.overrideWith(_TestAuthNotifier.new),
        recordControllerProvider.overrideWith(
          (ref) => RecordController(
            ref,
            readFreeStorage: () async => freeStorageBytes,
            connectChannel: (_) {
              final channel = FakeRecordChannel();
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
  FakeRecordChannel get channel => channels.last;

  void roomStatus({
    String myId = 'cam',
    bool iAmMaster = false,
    Map<String, dynamic> extra = const {},
  }) {
    channel.fromServer('roomStatus', {
      'roomId': '123',
      'expectedCameraCount': 2,
      'myMemberId': myId,
      'members': [
        {'id': 'host', 'cameraIndex': null, 'isMaster': !iAmMaster, 'isReady': true},
        {'id': myId, 'cameraIndex': 1, 'isMaster': iAmMaster, 'isReady': false},
      ],
      ...extra,
    });
  }

  /// Opens room 123 as its host and lets the server confirm it.
  void hostRoom(FakeAsync async) {
    controller.createRoom(2);
    async.flushMicrotasks();
    roomStatus(myId: 'host-1', iAmMaster: true);
    async.flushMicrotasks();
  }

  /// Joins room 123 as camera 2 and lets the server confirm it.
  void joinAsCamera(FakeAsync async) {
    controller.joinRoom('123', 1);
    async.flushMicrotasks();
    roomStatus();
    async.flushMicrotasks();
  }
}
