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

/// The pit camera with its six anchors, which say where the board's candidates can be.
bool _pitIsCalibrated(RecordState state) =>
    isTakeoffBoardCamera(state) && state.anchorResult?.points.length == 6;

bool _betweenTakes(RecordState state) =>
    state.status != RecordStatus.recording && state.status != RecordStatus.uploading;

bool canSelectTakeoffBoard(RecordState state) => _pitIsCalibrated(state) && _betweenTakes(state);

/// Whether the white board is in view at all: the pit camera between takes, until its six anchors
/// let it list the board's candidates instead. Only the pit camera looks for the board; the
/// runway cameras never do (the analysis takes the board from the pit camera alone).
bool _checksBoardInView(RecordState state) =>
    isTakeoffBoardCamera(state) && _betweenTakes(state) && !_pitIsCalibrated(state);

/// This camera's latest whole-frame look; [box] is the board seen, as fractions of the preview.
class _BoardSighting {
  const _BoardSighting(this.room, this.camera, this.box);

  final String? room;
  final int? camera;
  final Rect? box;

  bool matches(RecordState state) => room == state.roomId && camera == state.myCameraIndex;
}

final _boardSightingProvider = StateProvider.autoDispose<_BoardSighting?>((ref) => null);

_BoardSighting? _matchingSighting(_BoardSighting? sighting, RecordState state) =>
    sighting?.matches(state) == true ? sighting : null;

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

/// Looks at what the preview shows now, when this camera has something to look for: whether the
/// white board is in view at all, or (pit camera with its anchors) the candidates to choose from.
/// A set of displayed candidates stays in place until the user chooses or requests a rescan.
Future<void> checkTakeoffBoardOnPreview(WidgetRef ref, GlobalKey previewKey) async {
  final record = ref.read(recordControllerProvider);
  if (_checksBoardInView(record)) return _findBoardInView(ref, previewKey, record);
  final anchor = record.anchorResult;
  if (!canSelectTakeoffBoard(record) || anchor == null || anchor.takeoffLine != null) return;
  final choiceProvider = ref.read(_boardChoiceProvider.notifier);
  final before = choiceProvider.state;
  final current = _matchingChoice(before, record);
  if (current?.candidates.isNotEmpty == true) return;
  final choice = _BoardChoice(record.roomId, anchor, record.runningDirection, []);
  try {
    final frame = await _previewFrame(previewKey);
    if (frame == null) return;
    final search = TakeoffBoardSearch([
      for (final p in anchor.points) Offset(p.x, p.y),
    ], record.runningDirection);
    final candidates = await compute(_detectCandidates, (frame, search));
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

Future<void> _findBoardInView(WidgetRef ref, GlobalKey previewKey, RecordState record) async {
  final sighting = _BoardSighting(record.roomId, record.myCameraIndex, null);
  try {
    final frame = await _previewFrame(previewKey);
    if (frame == null) return;
    final box = await compute(_detectBoardInView, frame);
    if (!ref.context.mounted) return;
    final latest = ref.read(recordControllerProvider);
    if (!sighting.matches(latest) || !_checksBoardInView(latest)) return;
    ref.read(_boardSightingProvider.notifier).state = _BoardSighting(
      sighting.room,
      sighting.camera,
      box,
    );
  } catch (e) {
    if (kDebugMode) print('即時踏板偵測失敗: $e');
  }
}

/// The preview's pixels at the analysis size, as raw RGBA.
typedef _Frame = ({Uint8List rgba, int width, int height});

Future<_Frame?> _previewFrame(GlobalKey previewKey) async {
  final image = await _capturePreview(previewKey);
  if (image == null) return null;
  try {
    final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (rgba == null) return null;
    return (rgba: rgba.buffer.asUint8List(), width: image.width, height: image.height);
  } finally {
    image.dispose();
  }
}

/// The board found anywhere in the frame, as fractions of it; null when there is none.
Rect? _detectBoardInView(_Frame frame) {
  final (:rgba, :width, :height) = frame;
  final d = detectTakeoffBoard(rgba, width, height);
  if (!d.found) return null;
  return Rect.fromLTRB(
    d.left! / width,
    d.top! / height,
    (d.right! + 1) / width,
    (d.bottom! + 1) / height,
  );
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

List<TakeoffBoardCandidate> _detectCandidates((_Frame, TakeoffBoardSearch) input) {
  final ((:rgba, :width, :height), search) = input;
  return detectTakeoffBoard(rgba, width, height, search: search).candidates;
}

class TakeoffBoardBadge extends ConsumerWidget {
  const TakeoffBoardBadge({super.key, required this.previewKey});

  final GlobalKey previewKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recordControllerProvider);
    if (_checksBoardInView(state)) {
      final (icon, label) = switch (_matchingSighting(ref.watch(_boardSightingProvider), state)) {
        null => (Icons.search, '正在找踏板'),
        _BoardSighting(box: null) => (Icons.visibility_off, '看不到白色踏板，請讓踏板入鏡'),
        _ => (Icons.check_circle, '看得到白色踏板'),
      };
      return _Badge(icon: icon, label: label);
    }
    final choice = _matchingChoice(ref.watch(_boardChoiceProvider), state);
    if (!_pitIsCalibrated(state)) return const SizedBox.shrink();
    final locked = state.anchorResult!.takeoffLine != null;
    final canEdit = canSelectTakeoffBoard(state);
    if (!canEdit && !locked) return const SizedBox.shrink();
    final count = choice?.candidates.length ?? 0;
    final (icon, label) = switch ((locked, count)) {
      (true, _) => (Icons.lock, '起跳線已鎖定'),
      // the server finds the board in the first frame when none is chosen here
      (_, > 0) => (Icons.touch_app, '點一下正確的踏板（$count 個黃框）・不選會自動判斷'),
      _ => (Icons.search, choice == null ? '正在找踏板' : '沒找到踏板・不選會自動判斷'),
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
      // also when not locked: a line locked earlier must not come back with the same anchors
      ref.read(recordControllerProvider.notifier).setTakeoffBoardLine(null);
      ref.read(_boardChoiceProvider.notifier).state = null;
    }

    return _Badge(
      icon: icon,
      label: label,
      locked: locked,
      actions: [
        if (canEdit) ...[
          if (locked || count > 0) _BoardAction(label: '重搜', onPressed: searchAgain),
          if (!locked) _BoardAction(label: '手動選板', onPressed: manual),
        ],
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.label,
    this.locked = false,
    this.actions = const [],
  });

  final IconData icon;
  final String label;
  final bool locked;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Material(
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
          ...actions,
        ],
      ),
    ),
  );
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
    if (_checksBoardInView(state)) {
      final box = _matchingSighting(ref.watch(_boardSightingProvider), state)?.box;
      if (box == null) return const SizedBox.shrink();
      return IgnorePointer(
        child: LayoutBuilder(
          builder: (context, constraints) => CustomPaint(
            painter: TakeoffBoardOverlayPainter(constraints.biggest, sighted: box),
            size: constraints.biggest,
          ),
        ),
      );
    }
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
        final painter = TakeoffBoardOverlayPainter(size, candidates: candidates, line: line);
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
  const TakeoffBoardOverlayPainter(
    this.imageSize, {
    this.candidates = const [],
    this.line,
    this.sighted,
  });

  final Size imageSize;
  final List<TakeoffBoardCandidate> candidates;
  final TakeoffBoardLine? line;

  /// The white board seen in the whole frame, as fractions of the preview.
  final Rect? sighted;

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
    void frame(Rect box, Color color) {
      final rect = box.inflate(4);
      canvas.drawRect(rect, outline);
      canvas.drawRect(
        rect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    for (final candidate in candidates) {
      frame(_box(candidate), yellow);
    }
    if (sighted case final box?) {
      frame(Rect.fromPoints(pixel(box.topLeft), pixel(box.bottomRight)), green);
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
      old.imageSize != imageSize ||
      old.candidates != candidates ||
      old.line != line ||
      old.sighted != sighted;
}
