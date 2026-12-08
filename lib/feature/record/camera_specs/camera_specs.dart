import 'dart:math';

/// The resolution and frame rate a device's camera actually delivers; null fields were not reported.
class CameraSpecs {
  final int? width;
  final int? height;
  final int? fps;

  const CameraSpecs({this.width, this.height, this.fps});

  factory CameraSpecs.fromJson(Map<String, dynamic> json) => CameraSpecs(
    width: (json['width'] as num?)?.round(),
    height: (json['height'] as num?)?.round(),
    fps: (json['fps'] as num?)?.round(),
  );

  Map<String, dynamic> toJson() => {'width': width, 'height': height, 'fps': fps};

  /// e.g. "1080p", "720p", or "1600×1200" for other sizes; empty when unknown.
  String get resolutionLabel {
    if (width == null || height == null) return '';
    final shortSide = min(width!, height!);
    final longSide = max(width!, height!);
    if (shortSide >= 1000 && shortSide <= 1120) return '1080p';
    if (shortSide >= 700 && shortSide <= 750) return '720p';
    if (shortSide >= 450 && shortSide <= 500) return '480p';
    return '$longSide×$shortSide';
  }

  /// True when the camera reported a frame rate clearly different from [expectedFps]
  /// (browsers may report e.g. 59.94 for 60).
  bool fpsDiffersFrom(int expectedFps) => fps != null && (fps! - expectedFps).abs() > 2;
}
