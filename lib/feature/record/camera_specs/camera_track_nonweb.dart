import 'package:camera/camera.dart';

import 'camera_specs.dart';

/// The app's camera plugin gives no way to read the frame rate it settled on: it uses the
/// requested fps, or silently the closest one the camera supports at this resolution. So the
/// fps here is the requested one (current iPhones record 1080p at 60).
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
