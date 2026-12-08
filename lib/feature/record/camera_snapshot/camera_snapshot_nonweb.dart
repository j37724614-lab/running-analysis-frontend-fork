import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as img;

const double _longestSide = 640;
const int _jpegQuality = 60;

/// A JPEG (base64) of what the camera preview shows, for the host; null when there is none.
///
/// Taken from the preview on screen (the RepaintBoundary at [previewKey]), not from the camera,
/// so it does not get in the way of a recording. Encoded in a background isolate.
Future<String?> captureCameraSnapshot(GlobalKey previewKey) async {
  final boundary = previewKey.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary || !boundary.attached || !boundary.hasSize) return null;
  if (boundary.size.isEmpty) return null;
  final image = await boundary.toImage(pixelRatio: snapshotPixelRatio(boundary.size));
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (bytes == null) return null;
    return compute(
      encodeRgbaAsBase64Jpeg,
      RgbaFrame(width: image.width, height: image.height, pixels: bytes.buffer.asUint8List()),
    );
  } finally {
    image.dispose();
  }
}

/// Scales the preview so that its longest side is 640 pixels.
@visibleForTesting
double snapshotPixelRatio(Size previewSize) =>
    _longestSide / math.max(previewSize.width, previewSize.height);

class RgbaFrame {
  const RgbaFrame({required this.width, required this.height, required this.pixels});

  final int width;
  final int height;
  final Uint8List pixels;
}

@visibleForTesting
String encodeRgbaAsBase64Jpeg(RgbaFrame frame) {
  final image = img.Image.fromBytes(
    width: frame.width,
    height: frame.height,
    bytes: frame.pixels.buffer,
    numChannels: 4,
  );
  return base64Encode(img.encodeJpg(image, quality: _jpegQuality));
}
