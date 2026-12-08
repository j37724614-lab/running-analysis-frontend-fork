import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/lens/back_lens_ids.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_record_channel.dart';

const _channel = MethodChannel('running_analysis/camera_lenses');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  var asked = 0;

  setUp(() {
    asked = 0;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      asked++;
      expect(call.method, 'backLensIds');
      return {'main': 'id-wide', 'ultraWide': null};
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(_channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('iOS tells the main and ultra-wide lenses', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final ids = await readBackLensIds();
    expect(ids.main, 'id-wide');
    expect(ids.ultraWide, isNull);
  });

  test('other platforms are not asked', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final ids = await readBackLensIds();
    expect(asked, 0);
    expect((ids.main, ids.ultraWide), (null, null));
  });

  test('an App that does not answer tells nothing', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(_channel, null);
    final ids = await readBackLensIds();
    expect((ids.main, ids.ultraWide), (null, null));
  });

  group('the room keeps the camera\'s zoom', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('until the phone leaves the room', () {
      fakeAsync((async) {
        final h = RecordHarness();
        async.flushMicrotasks();
        h.joinAsCamera(async);
        expect(h.state.cameraZoom, 1.0);

        h.controller.setCameraZoom(0.5);
        expect(h.state.cameraZoom, 0.5);

        h.controller.leaveRoom();
        expect(h.state.cameraZoom, 1.0);
        h.container.dispose();
      });
    });
  });
}
