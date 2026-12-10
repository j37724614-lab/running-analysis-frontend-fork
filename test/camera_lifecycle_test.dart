import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/camera_lifecycle.dart';

CameraLifecycleAction _action(
  AppLifecycleState lifecycle, {
  bool cameraInUse = false,
  bool cameraOpen = true,
  bool cameraOpening = false,
  bool wasInterrupted = false,
}) => cameraActionOnLifecycle(
  lifecycle,
  cameraInUse: cameraInUse,
  cameraOpen: cameraOpen,
  cameraOpening: cameraOpening,
  wasInterrupted: wasInterrupted,
);

void main() {
  group('leaving the App', () {
    for (final lifecycle in [AppLifecycleState.paused, AppLifecycleState.hidden]) {
      test('$lifecycle lets a free camera go', () {
        expect(_action(lifecycle), CameraLifecycleAction.release);
      });

      test('$lifecycle keeps the camera mid-take and only notes the interruption', () {
        expect(_action(lifecycle, cameraInUse: true), CameraLifecycleAction.noteInterruption);
      });

      test('$lifecycle with no open camera notes the interruption', () {
        expect(_action(lifecycle, cameraOpen: false), CameraLifecycleAction.noteInterruption);
      });
    }

    test('inactive (Control Center, a notification) leaves the camera alone', () {
      expect(_action(AppLifecycleState.inactive), CameraLifecycleAction.none);
      expect(_action(AppLifecycleState.inactive, cameraOpen: false), CameraLifecycleAction.none);
    });
  });

  group('coming back', () {
    test('after an interruption the camera is opened again', () {
      expect(_action(AppLifecycleState.resumed, wasInterrupted: true), CameraLifecycleAction.reopen);
    });

    test('without a working camera it is opened again (e.g. permission given in Settings)', () {
      expect(_action(AppLifecycleState.resumed, cameraOpen: false), CameraLifecycleAction.reopen);
    });

    test('a camera that stayed open and was never interrupted is kept', () {
      expect(_action(AppLifecycleState.resumed), CameraLifecycleAction.none);
    });

    test('an opening under way (the first permission prompt) is left to finish', () {
      expect(
        _action(AppLifecycleState.resumed, cameraOpen: false, cameraOpening: true, wasInterrupted: true),
        CameraLifecycleAction.none,
      );
    });
  });

  group('opening the camera again after a failure', () {
    test('a busy camera is tried again up to three more times', () {
      final busy = CameraException('cameraAbort', 'busy');
      expect(shouldRetryCameraOpen(busy, failedAttempts: 1), isTrue);
      expect(shouldRetryCameraOpen(busy, failedAttempts: 3), isTrue);
      expect(shouldRetryCameraOpen(busy, failedAttempts: 4), isFalse);
      expect(shouldRetryCameraOpen(StateError('other'), failedAttempts: 1), isTrue);
    });

    test('a missing permission is not tried again', () {
      for (final code in ['CameraAccessDenied', 'CameraAccessDeniedWithoutPrompt',
          'CameraAccessRestricted', 'AudioAccessDenied', 'cameraPermission']) {
        final error = CameraException(code, null);
        expect(isCameraPermissionError(error), isTrue, reason: code);
        expect(shouldRetryCameraOpen(error, failedAttempts: 1), isFalse, reason: code);
      }
      expect(isCameraPermissionError(StateError('CameraAccessDenied')), isFalse);
    });
  });

  test('a take is locked to the landscape side the phone is held on, nothing otherwise', () {
    expect(landscapeCaptureOrientation(DeviceOrientation.landscapeLeft), DeviceOrientation.landscapeLeft);
    expect(landscapeCaptureOrientation(DeviceOrientation.landscapeRight), DeviceOrientation.landscapeRight);
    expect(landscapeCaptureOrientation(DeviceOrientation.portraitUp), isNull);
    expect(landscapeCaptureOrientation(DeviceOrientation.portraitDown), isNull);
  });
}
