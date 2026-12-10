import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// What the recording page does with the camera when the App leaves or comes back to the screen.
///
/// iOS interrupts the camera of an App in the background (another App, the lock screen). Back in
/// the App the camera does not always come back: the preview stays frozen or black and the next
/// take cannot start. So a free camera is let go on the way out and opened again on return.
enum CameraLifecycleAction {
  none,

  /// Left with the camera free: let it go now, open it again on return.
  release,

  /// Left mid-take (the take goes on) or without an open camera: open the camera again on return.
  noteInterruption,

  /// Back after an interruption, or without a working camera: open it again (once the take is
  /// over, if one is on).
  reopen,
}

CameraLifecycleAction cameraActionOnLifecycle(
  AppLifecycleState lifecycle, {
  required bool cameraInUse,
  required bool cameraOpen,
  required bool cameraOpening,
  required bool wasInterrupted,
}) {
  switch (lifecycle) {
    case AppLifecycleState.paused:
    case AppLifecycleState.hidden:
      return cameraOpen && !cameraInUse
          ? CameraLifecycleAction.release
          : CameraLifecycleAction.noteInterruption;
    case AppLifecycleState.resumed:
      // an opening under way (the first one asks for the camera permission, which also sends the
      // App through inactive and back) finishes on its own
      if (cameraOpening) return CameraLifecycleAction.none;
      return wasInterrupted || !cameraOpen ? CameraLifecycleAction.reopen : CameraLifecycleAction.none;
    case AppLifecycleState.inactive:
    case AppLifecycleState.detached:
      return CameraLifecycleAction.none;
  }
}

/// Opening the camera is tried this many more times after a failure, [cameraOpenRetryDelay] apart:
/// right after another App or the system let it go, the camera can still be busy for a moment.
const int cameraOpenRetries = 3;
const Duration cameraOpenRetryDelay = Duration(milliseconds: 500);

/// No camera (or microphone) permission: trying again cannot help until it is given in Settings.
bool isCameraPermissionError(Object error) {
  if (error is! CameraException) return false;
  final code = error.code.toLowerCase();
  return code.contains('denied') || code.contains('restricted') || code.contains('permission');
}

bool shouldRetryCameraOpen(Object error, {required int failedAttempts}) =>
    failedAttempts <= cameraOpenRetries && !isCameraPermissionError(error);

/// The orientation a take is locked to: the side the phone is held landscape on when it starts, so
/// turning or knocking the phone during the take does not turn the video. Null when the phone is
/// not held landscape (nothing is locked then).
DeviceOrientation? landscapeCaptureOrientation(DeviceOrientation deviceOrientation) =>
    switch (deviceOrientation) {
      DeviceOrientation.landscapeLeft || DeviceOrientation.landscapeRight => deviceOrientation,
      _ => null,
    };
