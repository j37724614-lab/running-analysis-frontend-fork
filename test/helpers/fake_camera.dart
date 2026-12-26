// The interface is the camera plugin's own way to replace the hardware in a test.
// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:io';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A phone's back cameras with a 1920x1080 preview: the main lens, which zooms up to [maxZoom], and
/// with [hasUltraWide] a second one. Taking a picture returns [picture].
class FakeCamera extends CameraPlatform {
  FakeCamera(this.picture, {this.maxZoom = 1, this.hasUltraWide = false});

  final Uint8List picture;
  final double maxZoom;
  final bool hasUltraWide;
  int picturesTaken = 0;
  bool isRecording = false;

  /// The names of the lenses opened, and the zoom levels asked for, in order.
  final List<String> openedLenses = [];
  final List<double> zoomLevels = [];

  @override
  Future<List<CameraDescription>> availableCameras() async => [
    for (final name in ['back', if (hasUltraWide) 'back ultra wide'])
      CameraDescription(name: name, lensDirection: CameraLensDirection.back, sensorOrientation: 0),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings mediaSettings,
  ) async {
    openedLenses.add(cameraDescription.name);
    return 1;
  }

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
  Future<double> getMaxZoomLevel(int cameraId) async => maxZoom;

  @override
  Future<void> setZoomLevel(int cameraId, double zoom) async => zoomLevels.add(zoom);

  @override
  Future<XFile> takePicture(int cameraId) async {
    picturesTaken++;
    return XFile.fromData(picture);
  }

  @override
  Future<void> lockCaptureOrientation(int cameraId, DeviceOrientation orientation) async {}

  @override
  Future<void> unlockCaptureOrientation(int cameraId) async {}

  @override
  Future<void> prepareForVideoRecording() async {}

  @override
  Future<void> startVideoCapturing(VideoCaptureOptions options) async => isRecording = true;

  @override
  Future<XFile> stopVideoRecording(int cameraId) async {
    isRecording = false;
    final folder = Directory.systemTemp.createTempSync('fake_recording');
    addTearDown(() => folder.deleteSync(recursive: true));
    final video = File('${folder.path}/take.mp4')..writeAsBytesSync(picture);
    return XFile(video.path, mimeType: 'video/mp4');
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
