import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';

/// How strongly an older trial's trail shows over the video: faint, so this trial's own trail
/// (burned into the video) stays the one that reads first.
const double _kTrailOpacity = 0.55;

/// Line width in the video's native pixels (a 1920-wide frame shows at about a third of that).
const double _kTrailWidth = 6;

/// The trials picked under 比較其他試跳, each one's hip trail drawn whole over this camera's video
/// in its chart color, faded. Laid out in the video's native pixels.
class ComparisonTrailsOverlay extends ConsumerWidget {
  final String runSessionId;
  final int cameraIndex;

  const ComparisonTrailsOverlay({super.key, required this.runSessionId, required this.cameraIndex});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trails = ref.watch(trialReviewComparisonTrailsProvider(runSessionId)).value;
    if (trails == null) return const SizedBox.shrink();
    final colors = assignTrialColors([
      runSessionId,
      ...ref.watch(trialReviewComparisonIdsProvider),
    ]);
    final lines = [
      for (final trail in trails.forCamera(cameraIndex))
        if (trail.points.length >= 2 && colors[trail.runSessionId] != null)
          TrailLine(trail.points, colors[trail.runSessionId]!.withValues(alpha: _kTrailOpacity)),
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(painter: ComparisonTrailsPainter(lines), size: Size.infinite),
    );
  }
}

class TrailLine {
  final List<Offset> points;
  final Color color;

  const TrailLine(this.points, this.color);
}

class ComparisonTrailsPainter extends CustomPainter {
  final List<TrailLine> lines;

  const ComparisonTrailsPainter(this.lines);

  @override
  void paint(Canvas canvas, Size size) {
    for (final line in lines) {
      final paint = Paint()
        ..color = line.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _kTrailWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(Path()..addPolygon(line.points, false), paint);
    }
  }

  @override
  bool shouldRepaint(ComparisonTrailsPainter oldDelegate) => oldDelegate.lines != lines;
}
