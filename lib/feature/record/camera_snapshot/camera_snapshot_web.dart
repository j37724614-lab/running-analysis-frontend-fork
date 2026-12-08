import 'dart:js_interop';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

const int _longestSide = 640;
const double _jpegQuality = 0.6;

/// A JPEG (base64) of what the camera preview shows, for the host; null when there is none.
///
/// The browser shows the camera in a <video> element, which a Flutter screenshot cannot see:
/// the frame is drawn from that element instead ([previewKey] is not needed here).
Future<String?> captureCameraSnapshot(GlobalKey previewKey) async {
  final video = _liveCameraVideo();
  if (video == null || video.videoWidth == 0 || video.videoHeight == 0) return null;
  final scale = _longestSide / math.max(video.videoWidth, video.videoHeight);
  final canvas = web.HTMLCanvasElement()
    ..width = (video.videoWidth * scale).round()
    ..height = (video.videoHeight * scale).round();
  final context = canvas.getContext('2d') as web.CanvasRenderingContext2D;
  context.drawImage(video, 0, 0, canvas.width, canvas.height);
  final dataUrl = canvas.toDataURL('image/jpeg', _jpegQuality.toJS);
  return dataUrl.substring(dataUrl.indexOf(',') + 1);
}

/// The <video> element showing a live camera (the camera preview).
web.HTMLVideoElement? _liveCameraVideo() {
  final videos = web.document.querySelectorAll('video');
  for (var i = 0; i < videos.length; i++) {
    final video = videos.item(i) as web.HTMLVideoElement;
    final source = video.srcObject;
    if (source == null || !source.isA<web.MediaStream>()) continue;
    if ((source as web.MediaStream).getVideoTracks().toDart.any((t) => t.readyState == 'live')) {
      return video;
    }
  }
  return null;
}
