import 'package:camera/camera.dart';

import 'camera_specs.dart';

/// On iOS/Android the camera plugin applies the requested frame rate or fails to initialize,
/// so the configured fps is what the camera records at.
Future<CameraSpecs?> readCameraSpecs(CameraController controller) async {
  final size = controller.value.previewSize;
  return CameraSpecs(
    width: size?.width.round(),
    height: size?.height.round(),
    fps: controller.mediaSettings.fps,
  );
}

/// Only the web needs this: the app's camera plugin applies the frame rate and zoom itself.
Future<bool> applyCameraConstraints({required int fps, double? zoom}) async => false;
