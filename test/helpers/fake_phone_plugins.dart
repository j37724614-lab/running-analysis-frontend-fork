import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers for the phone parts the recording page asks on opening: no sensors, one lens, and an
/// empty folder for recordings that wait for upload.
void fakePhonePlugins(WidgetTester tester) {
  final folder = Directory.systemTemp.createTempSync('phone_files');
  addTearDown(() => folder.deleteSync(recursive: true));
  SharedPreferences.setMockInitialValues({});
  final answers = <String, Object? Function(MethodCall)>{
    'dev.fluttercommunity.plus/sensors/method': (_) => null,
    'dev.fluttercommunity.plus/sensors/accelerometer': (_) => null,
    'plugins.flutter.io/path_provider': (_) => folder.path,
    'running_analysis/camera_lenses': (_) => null,
  };
  answers.forEach((name, answer) {
    final channel = MethodChannel(name);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => answer(call),
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
    );
  });
}
