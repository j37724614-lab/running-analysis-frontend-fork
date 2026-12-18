import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/entities/takeoff_board_line.dart';
import 'package:frontend/feature/anchor/pit_camera.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_detector.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_manual.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_search.dart';

const kTakeoffBoardLiveInterval = Duration(seconds: 3);

/// Only the pit camera's anchors describe the landing pit. The other cameras calibrate the runway.
bool isTakeoffBoardCamera(RecordState state) =>
    state.roomId != null &&
    isLongJumpPitCamera(
      isLongJump: state.isLongJump,
      cameraIndex: state.myCameraIndex,
      cameraCount: state.expectedCameraCount,
    );

bool canSelectTakeoffBoard(RecordState state) =>
    isTakeoffBoardCamera(state) &&
    state.anchorResult?.points.length == 6 &&
    state.status != RecordStatus.recording &&
    state.status != RecordStatus.uploading;

class _BoardChoice {
  const _BoardChoice(this.room, this.anchor, this.runningDirection, this.candidates);

  final String? room;
  final AnchorResult anchor;
  final String runningDirection;
  final List<TakeoffBoardCandidate> candidates;

  bool matches(RecordState state) =>
      room == state.roomId &&
      identical(anchor, state.anchorResult) &&
      runningDirection == state.runningDirection;
}

final _boardChoiceProvider = StateProvider.autoDispose<_BoardChoice?>((ref) => null);

_BoardChoice? _matchingChoice(_BoardChoice? choice, RecordState state) =>
    choice?.matches(state) == true ? choice : null;

/// A set of displayed candidates stays in place until the user chooses or requests a rescan.
Future<void> checkTakeoffBoardOnPreview(WidgetRef ref, GlobalKey previewKey) async {
  final record = ref.read(recordControllerProvider);
  final anchor = record.anchorResult;
  if (!canSelectTakeoffBoard(record) || anchor == null || anchor.takeoffLine != null) return;
  final choiceProvider = ref.read(_boardChoiceProvider.notifier);
  final before = choiceProvider.state;
  final current = _matchingChoice(before, record);
  if (current?.candidates.isNotEmpty == true) return;
  final choice = _BoardChoice(record.roomId, anchor, record.runningDirection, []);
  try {
    final image = await _capturePreview(previewKey);
    if (image == null) return;
    List<TakeoffBoardCandidate> candidates;
    try {
      final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (rgba == null) return;
      final search = TakeoffBoardSearch([
        for (final p in anchor.points) Offset(p.x, p.y),
      ], record.runningDirection);
      candidates = await compute(_detect, (
        rgba.buffer.asUint8List(),
        image.width,
        image.height,
        search,
      ));
    } finally {
      image.dispose();
    }
    if (!ref.context.mounted) return;
    final latest = ref.read(recordControllerProvider);
    if (!choice.matches(latest) ||
        !canSelectTakeoffBoard(latest) ||
        !identical(ref.read(_boardChoiceProvider), before)) {
      return;
    }
    ref.read(_boardChoiceProvider.notifier).state = _BoardChoice(
      choice.room,
      anchor,
      record.runningDirection,
      candidates,
    );
  } catch (e) {
    if (kDebugMode) print('即時踏板偵測失敗: $e');
  }
}

Future<ui.Image?> _capturePreview(GlobalKey previewKey) async {
  final boundary = previewKey.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary ||
      !boundary.attached ||
      !boundary.hasSize ||
      boundary.size.isEmpty) {
    return null;
  }
  final ratio = kBoardFrameLongSide / math.max(boundary.size.width, boundary.size.height);
  return boundary.toImage(pixelRatio: ratio);
}

List<TakeoffBoardCandidate> _detect((Uint8List, int, int, TakeoffBoardSearch) input) =>
    detectTakeoffBoard(input.$1, input.$2, input.$3, search: input.$4).candidates;

class TakeoffBoardBadge extends ConsumerWidget {
  const TakeoffBoardBadge({super.key, required this.previewKey});

  final GlobalKey previewKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recordControllerProvider);
    final choice = _matchingChoice(ref.watch(_boardChoiceProvider), state);
    if (!isTakeoffBoardCamera(state) || state.anchorResult?.points.length != 6) {
      return const SizedBox.shrink();
    }
    final locked = state.anchorResult!.takeoffLine != null;
    final canEdit = canSelectTakeoffBoard(state);
    if (!canEdit && !locked) return const SizedBox.shrink();
    final count = choice?.candidates.length ?? 0;
    final (icon, label) = switch ((locked, count)) {
      (true, _) => (Icons.lock, '起跳線已鎖定'),
      (_, > 0) => (Icons.touch_app, '點選黃色踏板候選（$count）'),
      _ => (Icons.search, choice == null ? '正在找踏板' : '未找到踏板'),
    };

    Future<void> manual() async {
      final anchor = state.anchorResult;
      final room = state.roomId;
      ui.Image? image;
      try {
        image = await _capturePreview(previewKey);
      } catch (e) {
        if (kDebugMode) print('無法擷取踏板畫面: $e');
      }
      if (image == null) return;
      if (!context.mounted) {
        image.dispose();
        return;
      }
      final beforeDialog = ref.read(recordControllerProvider);
      if (beforeDialog.roomId != room ||
          !identical(beforeDialog.anchorResult, anchor) ||
          !canSelectTakeoffBoard(beforeDialog)) {
        image.dispose();
        return;
      }
      final selected = await selectManualTakeoffLine(context, image);
      if (selected == null || !context.mounted) return;
      final latest = ref.read(recordControllerProvider);
      if (latest.roomId == room &&
          identical(latest.anchorResult, anchor) &&
          canSelectTakeoffBoard(latest)) {
        ref.read(recordControllerProvider.notifier).setTakeoffBoardLine(selected);
      }
    }

    void searchAgain() {
      if (locked) ref.read(recordControllerProvider.notifier).setTakeoffBoardLine(null);
      ref.read(_boardChoiceProvider.notifier).state = null;
    }

    return Material(
      color: locked ? const Color(0xDC007D64) : const Color(0xE3233144),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            Icon(icon, size: 15, color: locked ? Colors.white : const Color(0xFFFFDE67)),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
            if (canEdit) ...[
              if (locked || count > 0) _BoardAction(label: '重搜', onPressed: searchAgain),
              if (!locked) _BoardAction(label: '手動選板', onPressed: manual),
            ],
          ],
        ),
      ),
    );
  }
}

class _BoardAction extends StatelessWidget {
  const _BoardAction({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(40, 40),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    onPressed: onPressed,
    child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
  );
}

/// All hit tests and the confirmed line use the same image rectangle as the bare preview.
class TakeoffBoardBoxOverlay extends ConsumerWidget {
  const TakeoffBoardBoxOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recordControllerProvider);
    if (!isTakeoffBoardCamera(state)) return const SizedBox.shrink();
    final line = state.anchorResult?.takeoffLine;
    final canEdit = canSelectTakeoffBoard(state) && line == null;
    final choice = _matchingChoice(ref.watch(_boardChoiceProvider), state);
    final candidates = canEdit
        ? choice?.candidates ?? const <TakeoffBoardCandidate>[]
        : const <TakeoffBoardCandidate>[];
    if (candidates.isEmpty && line == null) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final painter = TakeoffBoardOverlayPainter(size, candidates, line);
        return GestureDetector(
          onTapUp: canEdit
              ? (details) {
                  final p = details.localPosition;
                  final record = ref.read(recordControllerProvider.notifier);
                  if (painter.candidateAt(p) case final candidate?) {
                    record.setTakeoffBoardLine(candidate.line);
                  }
                }
              : null,
          child: CustomPaint(painter: painter, size: size),
        );
      },
    );
  }
}

@visibleForTesting
class TakeoffBoardOverlayPainter extends CustomPainter {
  const TakeoffBoardOverlayPainter(this.imageSize, this.candidates, this.line);

  final Size imageSize;
  final List<TakeoffBoardCandidate> candidates;
  final TakeoffBoardLine? line;

  Offset pixel(Offset point) => Offset(point.dx * imageSize.width, point.dy * imageSize.height);
  Rect _box(TakeoffBoardCandidate c) =>
      Rect.fromPoints(pixel(c.box.topLeft), pixel(c.box.bottomRight));

  TakeoffBoardCandidate? candidateAt(Offset point) {
    TakeoffBoardCandidate? nearest;
    var distance = double.infinity;
    for (final candidate in candidates) {
      final box = _box(candidate);
      if (!box.inflate(20).contains(point)) continue;
      final hitDistance = box.contains(point) ? 0.0 : (point - box.center).distance;
      if (hitDistance < distance) {
        nearest = candidate;
        distance = hitDistance;
      }
    }
    return nearest;
  }

  @override
  bool hitTest(Offset position) => candidateAt(position) != null;

  @override
  void paint(Canvas canvas, Size size) {
    const yellow = Color(0xFFFFD740);
    const green = Color(0xFF00E676);
    final outline = Paint()
      ..color = Colors.black87
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    for (final candidate in candidates) {
      final box = _box(candidate).inflate(4);
      canvas.drawRect(box, outline);
      canvas.drawRect(
        box,
        Paint()
          ..color = yellow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    if (line case final selected?) {
      final (a, b) = (pixel(selected.first), pixel(selected.second));
      canvas.drawLine(a, b, outline);
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = green
          ..strokeWidth = 3,
      );
      canvas.drawCircle(a, 3, Paint()..color = green);
      canvas.drawCircle(b, 3, Paint()..color = green);
    }
  }

  @override
  bool shouldRepaint(TakeoffBoardOverlayPainter old) =>
      old.imageSize != imageSize || old.candidates != candidates || old.line != line;
}
