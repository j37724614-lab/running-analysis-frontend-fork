import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_detector.dart';

enum TakeoffBoardCheckStatus { checking, found, notFound, failed }

class TakeoffBoardCheck {
  const TakeoffBoardCheck(this.status, {this.detection});

  final TakeoffBoardCheckStatus status;
  final TakeoffBoardDetection? detection;
}

/// This camera's white-board check on the photo taken for its anchors; null before any.
final takeoffBoardCheckProvider = StateProvider<TakeoffBoardCheck?>((ref) => null);

/// Runs the board check on the anchor photo ([photo], JPEG/HEIC bytes from takePicture) and
/// publishes the result. A newer call wins over a slower older one.
Future<void> checkTakeoffBoardOnAnchorPhoto(WidgetRef ref, Uint8List photo) async {
  final notifier = ref.read(takeoffBoardCheckProvider.notifier);
  final check = TakeoffBoardCheck(TakeoffBoardCheckStatus.checking);
  notifier.state = check;
  TakeoffBoardCheck result;
  try {
    final detection = await detectTakeoffBoardInPhoto(photo);
    result = TakeoffBoardCheck(
      detection.found ? TakeoffBoardCheckStatus.found : TakeoffBoardCheckStatus.notFound,
      detection: detection,
    );
  } catch (e) {
    if (kDebugMode) print('白色踏板偵測失敗: $e');
    result = const TakeoffBoardCheck(TakeoffBoardCheckStatus.failed);
  }
  if (identical(notifier.state, check)) notifier.state = result;
}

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
  final image = frame.image;
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (bytes == null) throw StateError('no pixels');
    return compute(_detect, _Frame(bytes.buffer.asUint8List(), image.width, image.height));
  } finally {
    image.dispose();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
  }
}

class _Frame {
  const _Frame(this.rgba, this.width, this.height);
  final Uint8List rgba;
  final int width;
  final int height;
}

TakeoffBoardDetection _detect(_Frame frame) =>
    detectTakeoffBoard(frame.rgba, frame.width, frame.height);

/// 「白色踏板」 status under the anchor badge, for long-jump rooms once the anchors are set.
class TakeoffBoardBadge extends ConsumerWidget {
  const TakeoffBoardBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final show = ref.watch(recordControllerProvider.select((s) => s.isLongJump && s.anchorIsSet));
    final check = ref.watch(takeoffBoardCheckProvider);
    if (!show || check == null) return const SizedBox.shrink();
    final (icon, text, colour) = takeoffBoardBadgeLook(check.status);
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
            text,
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
