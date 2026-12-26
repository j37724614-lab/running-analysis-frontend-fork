import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/backend/rest_backend_repo.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/auth/auth_state.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/upload_queue/upload_queue_store.dart';
import 'package:frontend/feature/upload/upload_completion.dart';
import 'package:frontend/feature/upload/upload_controller.dart';
import 'package:frontend/feature/upload/upload_provider.dart';
import 'package:frontend/feature/upload/widget/upload_form_provider.dart';
import 'package:frontend/feature/upload/widget/upload_seperately_controller.dart';
import 'package:frontend/feature/upload/widget/upload_seperately_view.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stands in for the server: keeps the body of every upload request and answers each with [answer].
class _Server extends HttpOverrides {
  _Server(this._socket) {
    _socket.listen((request) async {
      final body = await utf8.decodeStream(request);
      if (request.uri.path.endsWith('/upload_seperately_new')) {
        bodies.add(jsonDecode(body) as Map<String, dynamic>);
        request.response
          ..statusCode = statusCode
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(answer));
      } else {
        request.response.add(_onePixelPng); // the video's thumbnail
      }
      await request.response.close();
    });
  }

  final HttpServer _socket;
  final List<Map<String, dynamic>> bodies = [];
  late int statusCode;
  late Map<String, dynamic> answer;

  void reset() {
    bodies.clear();
    statusCode = 200;
    answer = {
      'runnerId': 'runner-7',
      'runSessionId': 'session-9',
      'isAllUploaded': false,
      'unuploadedCameraIndexes': [0, 2],
    };
  }

  static Future<_Server> start() async => _Server(await HttpServer.bind('127.0.0.1', 0));
  Future<void> stop() => _socket.close(force: true);

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (_, _, _) => Socket.startConnect('127.0.0.1', _socket.port);
}

final _onePixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

/// The real requests, without sending the video itself.
class _Backend extends RestBackendRepo {
  @override
  Future<String> uploadVideo(int index, UploadVideoFile file) async => '0000abcd_cam${index + 1}';
}

class _SignedIn extends AuthNotifier {
  @override
  AuthState build() => AuthState.authenticated('token', 'tester');
}

/// A camera whose video is uploaded and anchored, as the screen has it before 提交.
class _UploadedVideo extends UploadSeperatelyController {
  _UploadedVideo(super.backend, super.ref, {AnchorResult? anchors}) {
    state = UploadSeperatelyState(
      thumbnail: 'http://thumbnail.test/a.png',
      tempVideoId: '0000abcd_cam1',
      anchorResult: anchors,
    );
  }
}

// Every number differs, so a value that lands in another's place shows.
const _anchors = AnchorResult(
  points: [AnchorPoint(0.1, 0.2), AnchorPoint(0.9, 0.3)],
  leftToMidDistanceM: 11,
  midToRightDistanceM: 13,
  runwayWidthM: 1.22,
  boardOffsetM: 2.5,
);
const _anchorsJson = {
  'points': [
    {'x': 0.1, 'y': 0.2},
    {'x': 0.9, 'y': 0.3},
  ],
  'leftToMidDistanceM': 11,
  'midToRightDistanceM': 13,
  'boardOffsetM': 2.5,
};

void main() {
  late _Server server;

  // One server for the whole file: the app keeps one HTTP client.
  setUpAll(() async => server = await _Server.start());
  tearDownAll(() => server.stop());
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server.reset();
  });

  group('the upload screen', () {
    Future<ProviderContainer> submit(
      WidgetTester tester, {
      required UploadFormData form,
      AnchorResult? anchors,
    }) async {
      final outer = HttpOverrides.current;
      HttpOverrides.global = server;
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith(_SignedIn.new),
          backendProvider.overrideWithValue(_Backend()),
          uploadSeperatelyFormProvider.overrideWith((ref) => form),
          uploadSelectedRunnerIdProvider.overrideWith((ref) => 'runner-7'),
          uploadSeperatelyControllerProvider.overrideWith(
            (ref) => _UploadedVideo(ref.watch(backendProvider), ref, anchors: anchors),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(uploadCompletionProvider, (_, _) {});
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('zh'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: SingleChildScrollView(child: UploadSeperatelyView())),
          ),
        ),
      );
      await tester.pump();
      final button = tester.widgetList<ElevatedButton>(find.byType(ElevatedButton)).last;
      await tester.runAsync(() async {
        button.onPressed!();
        for (var i = 0; i < 100 && container.read(uploadControllerProvider).isLoading; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      await tester.pump();
      HttpOverrides.global = outer;
      return container;
    }

    testWidgets('sends every value of the form under its own name', (tester) async {
      await submit(
        tester,
        form: UploadFormData(
          selectedDate: DateTime(2026, 12, 26),
          selectedTime: const TimeOfDay(hour: 14, minute: 8),
          fps: 30,
          note: '第三跳',
          isLongJump: true,
          runningDirection: RunningDirection.rightToLeft,
        ),
        anchors: _anchors,
      );

      expect(server.bodies, [
        {
          'runnerId': 'runner-7',
          'date': '2026-12-26 14:08:00',
          'cameraCount': 5,
          'fps': 30,
          'note': '第三跳',
          'isLongJump': true,
          'runningDirection': 'right_to_left',
          'cameraIndex': 0,
          'tempVideoId': '0000abcd_cam1',
          'anchors': _anchorsJson,
        },
      ]);
    });

    final plainRun = UploadFormData(
      selectedDate: DateTime(2026, 1, 2),
      selectedTime: const TimeOfDay(hour: 3, minute: 4),
      fps: 60,
      note: '',
      isLongJump: false,
    );

    testWidgets('sends a plain run without anchors, direction auto', (tester) async {
      await submit(tester, form: plainRun);

      expect(server.bodies.single, containsPair('anchors', null));
      expect(server.bodies.single, containsPair('isLongJump', false));
      expect(server.bodies.single, containsPair('runningDirection', 'auto'));
      expect(server.bodies.single, isNot(contains('runSessionId')));
    });

    testWidgets('opens nothing while cameras are missing', (tester) async {
      final container = await submit(tester, form: plainRun);

      expect(container.read(uploadCompletionProvider), isNull);
    });

    testWidgets('keeps the reason when the server refuses', (tester) async {
      server
        ..statusCode = 404
        ..answer = {'detail': 'Runner not found'};

      final container = await submit(tester, form: plainRun);

      expect(container.read(uploadControllerProvider).error, 'Runner not found');
      expect(container.read(uploadCompletionProvider), isNull);
    });
  });

  test('a queued recording sends every value of its snapshot under its own name', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final outer = HttpOverrides.current;
    HttpOverrides.global = server;
    addTearDown(() => HttpOverrides.global = outer);
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_SignedIn.new),
        backendProvider.overrideWithValue(_Backend()),
        uploadQueueStoreProvider.overrideWithValue(InMemoryUploadQueueStore()),
      ],
    );
    addTearDown(container.dispose);
    container.listen(recordControllerProvider, (_, _) {});

    final uploaded = await container
        .read(recordControllerProvider.notifier)
        .queueRecording(
          UploadVideoFile(bytes: Uint8List(3), filename: 'a.mp4', mimeType: 'video/mp4'),
          RecordingSnapshot(
            runSessionId: 'session-9',
            runnerId: 'runner-7',
            recordedAt: DateTime(2026, 12, 7, 15, 30, 21),
            cameraIndex: 2,
            cameraCount: 3,
            fps: 240,
            note: 'trial 4',
            isLongJump: true,
            runningDirection: RunningDirection.leftToRight,
            anchors: _anchors,
          ),
          uploadNow: true,
        );

    expect(uploaded, isTrue);
    expect(server.bodies, [
      {
        'runSessionId': 'session-9',
        'runnerId': 'runner-7',
        'date': '2026-12-07 15:30:21',
        'cameraCount': 3,
        'fps': 240,
        'note': 'trial 4',
        'isLongJump': true,
        'runningDirection': 'left_to_right',
        'cameraIndex': 2,
        'tempVideoId': '0000abcd_cam3',
        'anchors': _anchorsJson,
      },
    ]);
  });
}
