import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';

/// This phone's camera as the screens that show it need it: the camera page in the room and the
/// full-screen page are two views of one camera, which the camera page owns.
abstract interface class RecordCamera {
  /// Told when something below changed.
  Listenable get changes;

  /// The open camera; null while there is none. A camera that is being replaced is closed, so ask
  /// again on every build.
  CameraController? get controller;

  /// The camera is open and works.
  bool get isPreviewAvailable;

  /// The last take of this phone is being uploaded.
  bool get isUploading;

  /// The zoom as the built-in Camera numbers it; [minZoom] equals [maxZoom] when it cannot zoom.
  double get zoom;
  double get minZoom;
  double get maxZoom;
  bool get hasUltraWide;

  /// Follows the slider while it moves, on the open lens only.
  Future<void> previewZoom(double zoom);

  /// Moves to a zoom, with the other lens when that needs one.
  Future<void> setZoom(double zoom);

  /// The preview in the room page and the one in full screen, from which pictures are taken.
  GlobalKey get pagePreviewKey;
  GlobalKey get fullscreenPreviewKey;

  void enterFullscreen();

  /// Looks for the white take-off board on the preview now.
  Future<void> checkBoard();
}
