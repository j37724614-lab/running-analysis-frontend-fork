// The interface is the camera plugin's own way to replace the hardware in a test.
// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:typed_data';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';

/// One back camera with a 1920x1080 preview; taking a picture returns [picture].
class FakeCamera extends CameraPlatform {
  FakeCamera(this.picture);

  final Uint8List picture;
  int picturesTaken = 0;

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
    CameraDescription(name: 'back', lensDirection: CameraLensDirection.back, sensorOrientation: 0),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings mediaSettings,
  ) async => 1;

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {}

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) => Stream.value(
    const CameraInitializedEvent(1, 1920, 1080, ExposureMode.auto, false, FocusMode.auto, false),
  );

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() => const Stream.empty();

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) => const Stream.empty();

  @override
  Stream<CameraClosingEvent> onCameraClosing(int cameraId) => const Stream.empty();

  @override
  Future<double> getMinZoomLevel(int cameraId) async => 1;

  @override
  Future<double> getMaxZoomLevel(int cameraId) async => 1;

  @override
  Future<XFile> takePicture(int cameraId) async {
    picturesTaken++;
    return XFile.fromData(picture);
  }

  @override
  Widget buildPreview(int cameraId) => const ColoredBox(color: Color(0xFF334455));

  @override
  Future<void> pausePreview(int cameraId) async {}

  @override
  Future<void> resumePreview(int cameraId) async {}

  @override
  Future<void> dispose(int cameraId) async {}
}
