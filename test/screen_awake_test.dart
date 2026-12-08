import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/screen_awake/screen_awake.dart';

const _channel = MethodChannel('running_analysis/screen_awake');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(_channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    test(
      'on ${platform.name} the App is asked to keep the screen on, then to let it lock',
      () async {
        debugDefaultTargetPlatformOverride = platform;
        await setScreenAwake(true);
        await setScreenAwake(false);

        expect(calls.map((c) => c.method), ['setEnabled', 'setEnabled']);
        expect(calls.map((c) => c.arguments), [
          {'enabled': true},
          {'enabled': false},
        ]);
      },
    );
  }

  test('other platforms are left alone', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    await setScreenAwake(true);
    expect(calls, isEmpty);
  });

  test('an App that does not answer only means the screen locks as set', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(_channel, (_) async {
      throw PlatformException(code: 'boom');
    });
    await expectLater(setScreenAwake(true), completes);
    messenger.setMockMethodCallHandler(_channel, null); // no handler at all: MissingPluginException
    await expectLater(setScreenAwake(false), completes);
  });
}
