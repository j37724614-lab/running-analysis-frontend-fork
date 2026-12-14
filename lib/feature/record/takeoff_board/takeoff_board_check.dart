import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_detector.dart';

enum TakeoffBoardCheckStatus { checking, found, notFound, failed }

/// Where a check's frame came from: the anchor photo (another framing than the preview on
/// iPhones that shoot 4:3 photos) or the live preview (same box as the overlays).
enum TakeoffBoardSource { anchorPhoto, preview }

class TakeoffBoardCheck {
  const TakeoffBoardCheck(this.status, {this.detection, this.source, this.checkedAt});

  final TakeoffBoardCheckStatus status;
  final TakeoffBoardDetection? detection;
  final TakeoffBoardSource? source;
  final DateTime? checkedAt;

  /// The board's box as fractions of the preview, when this check found it on the preview.
  Rect? get previewBox {
    final d = detection;
    if (status != TakeoffBoardCheckStatus.found || source != TakeoffBoardSource.preview) {
      return null;
    }
    if (d == null || d.left == null) return null;
    return Rect.fromLTRB(
      d.left! / d.width,
      d.top! / d.height,
      (d.right! + 1) / d.width,
      (d.bottom! + 1) / d.height,
    );
  }
}

/// This camera's latest white-board check; null before any.
final takeoffBoardCheckProvider = StateProvider<TakeoffBoardCheck?>((ref) => null);

/// How often the live preview is checked (not while recording or uploading).
const kTakeoffBoardLiveInterval = Duration(seconds: 3);

/// Runs the board check on the anchor photo ([photo], JPEG/HEIC bytes from takePicture) and
/// publishes the result. A newer check wins over a slower older one.
Future<void> checkTakeoffBoardOnAnchorPhoto(WidgetRef ref, Uint8List photo) async {
  final notifier = ref.read(takeoffBoardCheckProvider.notifier);
  final check = TakeoffBoardCheck(TakeoffBoardCheckStatus.checking, checkedAt: DateTime.now());
  notifier.state = check;
  TakeoffBoardCheck result;
  try {
    result = _result(await detectTakeoffBoardInPhoto(photo), TakeoffBoardSource.anchorPhoto);
  } catch (e) {
    if (kDebugMode) print('白色踏板偵測失敗: $e');
    result = TakeoffBoardCheck(TakeoffBoardCheckStatus.failed, checkedAt: DateTime.now());
  }
  if (identical(notifier.state, check)) notifier.state = result;
}

/// One live check on what the preview at [previewKey] shows; keeps the last result when the
/// preview cannot be read (not laid out, camera closing).
Future<void> checkTakeoffBoardOnPreview(WidgetRef ref, GlobalKey previewKey) async {
  final notifier = ref.read(takeoffBoardCheckProvider.notifier);
  final before = notifier.state;
  try {
    final detection = await detectTakeoffBoardInPreview(previewKey);
    if (detection == null) return;
    // an anchor-photo check that started meanwhile is newer than this one
    if (!identical(notifier.state, before)) return;
    notifier.state = _result(detection, TakeoffBoardSource.preview);
  } catch (e) {
    if (kDebugMode) print('即時踏板偵測失敗: $e');
  }
}

TakeoffBoardCheck _result(TakeoffBoardDetection detection, TakeoffBoardSource source) =>
    TakeoffBoardCheck(
      detection.found ? TakeoffBoardCheckStatus.found : TakeoffBoardCheckStatus.notFound,
      detection: detection,
      source: source,
      checkedAt: DateTime.now(),
    );

/// Decodes [photo] at the analysis frame size (long side [kBoardFrameLongSide]) and detects the
/// board in a background isolate.
Future<TakeoffBoardDetection> detectTakeoffBoardInPhoto(Uint8List photo) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(photo);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  final scale = kBoardFrameLongSide / math.max(descriptor.width, descriptor.height);
  final codec = await descriptor.instantiateCodec(
    targetWidth: (descriptor.width * scale).round(),
    targetHeight: (descriptor.height * scale).round(),
  );
  final frame = await codec.getNextFrame();
  try {
    return await _detectImage(frame.image);
  } finally {
    frame.image.dispose();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
  }
}

/// Renders the camera preview at [previewKey] (a RepaintBoundary around the bare CameraPreview,
/// no overlays) at the analysis frame size and detects the board; null when there is no preview.
/// The preview texture is the capture session's 1080p stream, so this is close to a video frame.
Future<TakeoffBoardDetection?> detectTakeoffBoardInPreview(GlobalKey previewKey) async {
  final boundary = previewKey.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary || !boundary.attached || !boundary.hasSize) return null;
  if (boundary.size.isEmpty) return null;
  final ratio = kBoardFrameLongSide / math.max(boundary.size.width, boundary.size.height);
  final image = await boundary.toImage(pixelRatio: ratio);
  try {
    return await _detectImage(image);
  } finally {
    image.dispose();
  }
}

Future<TakeoffBoardDetection> _detectImage(ui.Image image) async {
  final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (bytes == null) throw StateError('no pixels');
  return compute(_detect, _Frame(bytes.buffer.asUint8List(), image.width, image.height));
}

class _Frame {
  const _Frame(this.rgba, this.width, this.height);
  final Uint8List rgba;
  final int width;
  final int height;
}

TakeoffBoardDetection _detect(_Frame frame) =>
    detectTakeoffBoard(frame.rgba, frame.width, frame.height);

bool _showBoardCheck(WidgetRef ref) =>
    ref.watch(recordControllerProvider.select((s) => s.isLongJump));

/// 「白色踏板」 status under the anchor badge, in long-jump rooms.
class TakeoffBoardBadge extends ConsumerWidget {
  const TakeoffBoardBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final check = ref.watch(takeoffBoardCheckProvider);
    if (!_showBoardCheck(ref) || check == null) return const SizedBox.shrink();
    final (icon, text, colour) = takeoffBoardBadgeLook(check.status);
    final at = check.checkedAt;
    final label = at == null || check.status == TakeoffBoardCheckStatus.checking
        ? text
        : '$text · ${takeoffBoardCheckTime(at)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansTC',
            ),
          ),
        ],
      ),
    );
  }
}

/// A green box around the board found on the live preview; put it over the preview, in the same
/// box as the CameraPreview.
class TakeoffBoardBoxOverlay extends ConsumerWidget {
  const TakeoffBoardBoxOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final box = ref.watch(takeoffBoardCheckProvider.select((c) => c?.previewBox));
    if (!_showBoardCheck(ref) || box == null) return const SizedBox.shrink();
    return CustomPaint(painter: TakeoffBoardBoxPainter(box), size: Size.infinite);
  }
}

@visibleForTesting
class TakeoffBoardBoxPainter extends CustomPainter {
  const TakeoffBoardBoxPainter(this.box);

  /// Fractions of the preview.
  final Rect box;

  /// Pixels added around the blob, so the thin board is not hidden under the line.
  static const _margin = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(
      box.left * size.width - _margin,
      box.top * size.height - _margin,
      box.right * size.width + _margin,
      box.bottom * size.height + _margin,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..color = const Color(0xFF00E676)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final text = TextPainter(
      text: const TextSpan(
        text: '踏板',
        style: TextStyle(
          color: Color(0xFF00E676),
          fontSize: 11,
          fontWeight: FontWeight.bold,
          fontFamily: 'NotoSansTC',
          shadows: [Shadow(blurRadius: 3, color: Colors.black)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, rect.topLeft - Offset(0, text.height + 2));
  }

  @override
  bool shouldRepaint(TakeoffBoardBoxPainter old) => old.box != box;
}

@visibleForTesting
String takeoffBoardCheckTime(DateTime at) =>
    '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}:'
    '${at.second.toString().padLeft(2, '0')}';

@visibleForTesting
(IconData, String, Color) takeoffBoardBadgeLook(TakeoffBoardCheckStatus status) => switch (status) {
  TakeoffBoardCheckStatus.checking => (Icons.hourglass_top, '偵測白色踏板中…', Colors.blueGrey),
  TakeoffBoardCheckStatus.found => (Icons.check_circle, '已偵測到白色踏板', const Color(0xFF00BFA5)),
  TakeoffBoardCheckStatus.notFound => (
    Icons.error_outline,
    '沒偵測到白色踏板：太遠太小、被蓋住，或周圍不是紅色跑道',
    Colors.deepOrange,
  ),
  TakeoffBoardCheckStatus.failed => (Icons.help_outline, '踏板偵測失敗，請重設錨點', Colors.grey),
};
