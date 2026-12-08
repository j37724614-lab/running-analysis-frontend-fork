import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:camera/camera.dart';
import 'package:web/web.dart' as web;

import 'camera_specs.dart';

/// What the browser actually negotiated with the camera (MediaStreamTrack.getSettings()); a
/// browser may not reach the requested frame rate, so this can differ from the FPS the host chose.
Future<CameraSpecs?> readCameraSpecs(CameraController controller) async {
  final settings = _liveVideoTrack()?.getSettings();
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

/// The resolution camera_web opened each track with, by track id.
final _openedConstraints = <String, JSObject>{};

/// Asks the browser to record the live camera track at [fps] (and [zoom]).
///
/// camera_web passes no frame rate when it opens the camera, so without this the browser picks
/// one. Its setZoomLevel replaces every constraint with the zoom alone, which would drop the
/// frame rate and resolution again, so on the web zoom goes through here too. The recording is
/// made from this same track. Returns false when no live camera track is shown.
Future<bool> applyCameraConstraints({required int fps, double? zoom}) async {
  final track = _liveVideoTrack();
  if (track == null) return false;
  final opened = _openedConstraints.putIfAbsent(track.id, () => track.getConstraints());
  final constraints = JSObject();
  for (final key in const ['width', 'height']) {
    final value = opened.getProperty<JSAny?>(key.toJS);
    if (value != null) constraints.setProperty(key.toJS, value);
  }
  constraints.setProperty('frameRate'.toJS, JSObject()..setProperty('ideal'.toJS, fps.toJS));
  if (zoom != null) constraints.setProperty('zoom'.toJS, zoom.toJS);
  await track.applyConstraints(constraints as web.MediaTrackConstraints).toDart;
  return true;
}

/// The first live camera track shown in a <video> element (the camera preview).
web.MediaStreamTrack? _liveVideoTrack() {
  final videos = web.document.querySelectorAll('video');
  for (var i = 0; i < videos.length; i++) {
    final source = (videos.item(i) as web.HTMLVideoElement).srcObject;
    if (source == null || !source.isA<web.MediaStream>()) continue;
    for (final track in (source as web.MediaStream).getVideoTracks().toDart) {
      if (track.readyState == 'live') return track;
    }
  }
  return null;
}
