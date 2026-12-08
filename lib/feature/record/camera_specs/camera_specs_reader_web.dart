import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:camera/camera.dart';
import 'package:web/web.dart' as web;

import 'camera_specs.dart';

/// What the browser actually negotiated with the camera (MediaStreamTrack.getSettings()); a
/// browser may ignore the requested frame rate, so this can differ from the FPS the host chose.
Future<CameraSpecs?> readCameraSpecs(CameraController controller) async {
  final settings = _liveVideoTrackSettings();
  int? read(String name) {
    final value = settings?.getProperty<JSAny?>(name.toJS);
    return value != null && value.isA<JSNumber>() ? (value as JSNumber).toDartDouble.round() : null;
  }

  final size = controller.value.previewSize;
  return CameraSpecs(
    width: read('width') ?? size?.width.round(),
    height: read('height') ?? size?.height.round(),
    fps: read('frameRate'),
  );
}

/// The settings of the first live camera track shown in a <video> element (the camera preview).
JSObject? _liveVideoTrackSettings() {
  final videos = web.document.querySelectorAll('video');
  for (var i = 0; i < videos.length; i++) {
    final source = (videos.item(i) as web.HTMLVideoElement).srcObject;
    if (source == null || !source.isA<web.MediaStream>()) continue;
    for (final track in (source as web.MediaStream).getVideoTracks().toDart) {
      if (track.readyState == 'live') return track.getSettings();
    }
  }
  return null;
}
