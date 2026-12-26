// Knee angles of the last approach steps (trial review, metrics panel), as one card in two parts:
// the angles per step for every selected trial (touchdown / min / flexion of the stance knee), and
// below them the continuous knee curve of the open trial with its stance phases, synced to the video.
// Tapping a step of the open trial zooms the curve onto it and seeks the video to its touchdown.
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:frontend/entities/knee_angles.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/chart_card.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:video_player/video_player.dart';

// ---------------------------------------------------------------- state

enum KneeMetric { touchdown, min, flexion }

final _kneeMetricProvider = StateProvider<KneeMetric>((ref) => KneeMetric.touchdown);

/// false: knee angle as the pipeline outputs it (180 = straight). true: flexion angle (0 = straight).
final _flexionModeProvider = StateProvider<bool>((ref) => false);

/// The slot the curve is zoomed onto; null = all of them.
final _zoomStepProvider = StateProvider<int?>((ref) => null);

// ---------------------------------------------------------------- labels

double? _metricValue(KneeStep step, KneeMetric m) => switch (m) {
  KneeMetric.touchdown => step.touchdownDeg,
  KneeMetric.min => step.minDeg,
  KneeMetric.flexion => step.flexionDeg,
};

String _slotLabel(BuildContext context, int index) => index == kneeSlots - 1
    ? context.l10n.reviewTakeoffStep
    : context.l10n.reviewNthLastStep((kneeSlots - index).toString());

String _footLabel(BuildContext context, String foot) =>
    foot == 'left' ? context.l10n.reviewLeftAbbr : context.l10n.reviewRightAbbr;

String _kneeFlag(BuildContext context, String flag) {
  switch (flag) {
    case '左右腳在支撐期內被互換過':
      return context.l10n.reviewFeetSwapped;
    case '著地點驗證未通過':
      return context.l10n.reviewContactUnverified;
  }
  final bend = RegExp(r'^著地時([左右])膝比另一腳彎 (\d+)°，可能左右腳錯置$').firstMatch(flag);
  if (bend == null) return flag;
  final foot = bend[1] == '左' ? context.l10n.reviewLeftKnee : context.l10n.reviewRightKnee;
  return context.l10n.reviewPossibleSwap(foot, bend[2]!);
}

/// A knee angle on the picked scale.
double _onScale(double kneeDeg, bool flexion) => flexion ? 180 - kneeDeg : kneeDeg;

String _degrees(double? v) => v == null ? '—' : '${v.round()}°';

String _kneeDegrees(double? kneeDeg, bool flexion) =>
    _degrees(kneeDeg == null ? null : _onScale(kneeDeg, flexion));

String _metricName(BuildContext context, KneeMetric m, bool flexion) => switch (m) {
  KneeMetric.touchdown =>
    flexion ? context.l10n.reviewTouchdownFlexion : context.l10n.reviewTouchdownKnee,
  KneeMetric.min => flexion ? context.l10n.reviewMaxFlexion : context.l10n.reviewMinKnee,
  KneeMetric.flexion => context.l10n.reviewKneeFlexion,
};

const _leftColor = Color(0xFF1E88E5);
const _rightColor = Color(0xFFE53935);
Color _footColor(String foot) => foot == 'left' ? _leftColor : _rightColor;

void _seek(WidgetRef ref, String runSessionId, KneeMoment? loc) {
  final controller = ref.read(trialVideoControllerProvider(runSessionId)).value;
  if (controller == null || loc == null) return;
  controller.seekTo(loc.cam, Duration(microseconds: (loc.videoSec * 1e6).round()));
}

// ---------------------------------------------------------------- the card the metrics panel mounts

/// The metrics panel's knee tab: key angles (all selected trials) + curve (open trial).
class KneeAnglesPanel extends StatelessWidget {
  final String runSessionId;
  final List<String> trialIds;
  final Map<String, Color> trialColors;
  final Map<String, String> trialLabels;

  const KneeAnglesPanel({
    super.key,
    required this.runSessionId,
    required this.trialIds,
    required this.trialColors,
    required this.trialLabels,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KneeKeyAnglesCard(
          runSessionId: runSessionId,
          trialIds: trialIds,
          trialColors: trialColors,
          trialLabels: trialLabels,
        ),
        const SizedBox(height: 8),
        KneeCurveCard(runSessionId: runSessionId, height: 200),
      ],
    );
  }
}

// ---------------------------------------------------------------- axes of both charts

const _noAxis = AxisTitles(sideTitles: SideTitles(showTitles: false));

const _degreeAxis = AxisTitles(
  sideTitles: SideTitles(
    showTitles: true,
    reservedSize: 36,
    interval: 20,
    getTitlesWidget: _degreeTitle,
  ),
);

Widget _degreeTitle(double value, TitleMeta _) =>
    Text('${value.round()}°', style: const TextStyle(fontSize: 10));

// ---------------------------------------------------------------- key angles per step

class KneeKeyAnglesCard extends ConsumerWidget {
  final String runSessionId;
  final List<String> trialIds;
  final Map<String, Color> trialColors;
  final Map<String, String> trialLabels;

  const KneeKeyAnglesCard({
    super.key,
    required this.runSessionId,
    required this.trialIds,
    required this.trialColors,
    required this.trialLabels,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flexion = ref.watch(_flexionModeProvider);
    final trials = <String, KneeAngles>{};
    for (final id in trialIds) {
      final angles = ref.watch(trialReviewKneeAnglesProvider(id)).value;
      if (angles != null) trials[id] = angles;
    }
    final hasSteps = trials.values.any((angles) => angles.steps.isNotEmpty);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.reviewKneeStanceTitle,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 6),
          const _KeyAngleControls(),
          const SizedBox(height: 8),
          if (!trials.containsKey(runSessionId))
            _openTrialPending(context, ref)
          else if (!hasSteps)
            Center(child: Text(context.l10n.reviewNoKneeAngles)),
          if (hasSteps) ...[
            _KeyAnglesChart(runSessionId: runSessionId, trials: trials, trialColors: trialColors),
            const SizedBox(height: 8),
            _KeyAnglesTable(
              runSessionId: runSessionId,
              trials: trials,
              trialColors: trialColors,
              trialLabels: trialLabels,
            ),
          ],
          const SizedBox(height: 6),
          Text(
            [
              flexion ? context.l10n.reviewKneeFormatFlexion : context.l10n.reviewKneeFormatAngle,
              context.l10n.reviewKneeSeekAndZoom,
              context.l10n.reviewKneeStanceNote,
            ].join(' '),
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  /// The open trial's angles are not here: still loading, or why they could not be read.
  Widget _openTrialPending(BuildContext context, WidgetRef ref) {
    final angles = ref.watch(trialReviewKneeAnglesProvider(runSessionId));
    if (!angles.hasError) return const Center(child: CircularProgressIndicator());
    return Text(
      context.l10n.reviewKneeReadFailed('${angles.error}'),
      style: const TextStyle(color: Colors.red),
    );
  }
}

/// Which angle the chart shows, and on which scale.
class _KeyAngleControls extends ConsumerWidget {
  const _KeyAngleControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metric = ref.watch(_kneeMetricProvider);
    final flexion = ref.watch(_flexionModeProvider);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SegmentedButton<KneeMetric>(
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          showSelectedIcon: false,
          segments: [
            for (final m in KneeMetric.values)
              ButtonSegment(
                value: m,
                label: Text(_metricName(context, m, flexion), style: const TextStyle(fontSize: 12)),
              ),
          ],
          selected: {metric},
          onSelectionChanged: (s) => ref.read(_kneeMetricProvider.notifier).state = s.first,
        ),
        FilterChip(
          label: Text(
            flexion ? context.l10n.reviewFlexionScale : context.l10n.reviewKneeScale,
            style: const TextStyle(fontSize: 12),
          ),
          selected: flexion,
          onSelected: (v) => ref.read(_flexionModeProvider.notifier).state = v,
        ),
      ],
    );
  }
}

/// The picked angle at each of the last touchdowns, one line per trial.
class _KeyAnglesChart extends ConsumerWidget {
  final String runSessionId;
  final Map<String, KneeAngles> trials;
  final Map<String, Color> trialColors;

  const _KeyAnglesChart({
    required this.runSessionId,
    required this.trials,
    required this.trialColors,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metric = ref.watch(_kneeMetricProvider);
    final flexion = ref.watch(_flexionModeProvider);
    final zoom = ref.watch(_zoomStepProvider);
    final lines = [
      for (final MapEntry(key: id, value: angles) in trials.entries)
        _line(id, angles.slots, _spots(angles.slots, metric, flexion)),
    ];
    final (minY, maxY) = _rangeOf([
      for (final line in lines)
        for (final spot in line.spots) spot.y,
    ]);
    return SizedBox(
      height: 170,
      child: LineChart(
        LineChartData(
          minX: -0.3,
          maxX: kneeSlots - 0.7,
          minY: minY,
          maxY: maxY,
          lineBarsData: lines,
          borderData: FlBorderData(show: true),
          extraLinesData: ExtraLinesData(
            verticalLines: [
              if (zoom != null)
                VerticalLine(x: zoom.toDouble(), color: Colors.black26, strokeWidth: 18),
            ],
          ),
          titlesData: FlTitlesData(
            topTitles: _noAxis,
            rightTitles: _noAxis,
            leftTitles: _degreeAxis,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (value, _) => _slotTitle(context, value),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static List<FlSpot> _spots(List<KneeStep?> slots, KneeMetric metric, bool flexion) {
    // the flexion during stance is a difference: the same on both scales
    final flips = flexion && metric != KneeMetric.flexion;
    return [
      for (final (i, step) in slots.indexed)
        if (step != null)
          if (_metricValue(step, metric) case final value?)
            FlSpot(i.toDouble(), _onScale(value, flips)),
    ];
  }

  LineChartBarData _line(String id, List<KneeStep?> slots, List<FlSpot> spots) {
    final color = trialColors[id]!;
    return LineChartBarData(
      spots: spots,
      color: color,
      barWidth: id == runSessionId ? 3 : 2,
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, _, _, _) {
          final warn = slots[spot.x.round()]?.flags.isNotEmpty ?? false;
          return FlDotCirclePainter(
            radius: warn ? 6 : 4,
            color: warn ? Colors.white : color,
            strokeWidth: 2,
            strokeColor: color,
          );
        },
      ),
    );
  }

  /// Whole tens around the values, with ten degrees of room.
  static (double, double) _rangeOf(List<double> ys) {
    if (ys.isEmpty) return (0, 180);
    final low = (ys.reduce(math.min) / 10).floor() * 10 - 10.0;
    return (math.max(0, low), (ys.reduce(math.max) / 10).ceil() * 10 + 10.0);
  }

  static Widget _slotTitle(BuildContext context, double value) {
    if ((value - value.round()).abs() > 0.01 || value < 0 || value > kneeSlots - 1) {
      return const SizedBox.shrink();
    }
    return Text(_slotLabel(context, value.round()), style: const TextStyle(fontSize: 11));
  }
}

const _stepLabelStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.bold);

/// Every trial's angles per step: a table, or cards when it is too narrow for one.
class _KeyAnglesTable extends StatelessWidget {
  final String runSessionId;
  final Map<String, KneeAngles> trials;
  final Map<String, Color> trialColors;
  final Map<String, String> trialLabels;

  const _KeyAnglesTable({
    required this.runSessionId,
    required this.trials,
    required this.trialColors,
    required this.trialLabels,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(13) / 13;
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 580 * textScale
          ? _cards(constraints.maxWidth, textScale)
          : _table(context),
    );
  }

  Widget _cards(double width, double textScale) {
    const gap = 8.0;
    final cardWidth = width >= 280 * textScale ? (width - gap) / 2 : width;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final id in trials.keys) ...[
          Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: _trialLabel(id)),
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (var i = 0; i < kneeSlots; i++)
                SizedBox(width: cardWidth, child: _step(id, i, isCard: true)),
            ],
          ),
        ],
      ],
    );
  }

  Widget _table(BuildContext context) {
    return Table(
      columnWidths: const {0: IntrinsicColumnWidth()},
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          children: [
            const SizedBox.shrink(),
            for (var i = 0; i < kneeSlots; i++)
              Center(
                child: Text(
                  _slotLabel(context, i),
                  textAlign: TextAlign.center,
                  style: _stepLabelStyle,
                ),
              ),
          ],
        ),
        for (final id in trials.keys)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
                child: _trialLabel(id),
              ),
              for (var i = 0; i < kneeSlots; i++) Center(child: _step(id, i, isCard: false)),
            ],
          ),
      ],
    );
  }

  Widget _step(String id, int slot, {required bool isCard}) => _KeyAngleStep(
    step: trials[id]!.slots[slot],
    slot: slot,
    isCard: isCard,
    openRunSessionId: id == runSessionId ? id : null,
  );

  Widget _trialLabel(String id) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      legendDot(trialColors[id]!),
      const SizedBox(width: 4),
      Flexible(child: Text(trialLabels[id] ?? id, style: const TextStyle(fontSize: 12))),
    ],
  );
}

/// One step of one trial: stance foot, angle pair and flexion together. A step of the open trial can
/// be tapped to zoom the curve onto it.
class _KeyAngleStep extends ConsumerWidget {
  final KneeStep? step;
  final int slot;

  /// With its own label and border, instead of in a table.
  final bool isCard;

  /// Set when this step is of the open trial.
  final String? openRunSessionId;

  const _KeyAngleStep({
    required this.step,
    required this.slot,
    required this.isCard,
    this.openRunSessionId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = this.step;
    final openId = openRunSessionId;
    final isValid = step != null && step.valid;
    final zoom = ref.watch(_zoomStepProvider);
    final isZoomed = openId != null && zoom == slot;
    final content = Container(
      padding: EdgeInsets.symmetric(horizontal: isCard ? 8 : 0, vertical: isCard ? 8 : 4),
      decoration: BoxDecoration(
        color: isZoomed ? Colors.amber.withValues(alpha: 0.2) : null,
        border: isCard ? Border.all(color: Theme.of(context).colorScheme.outlineVariant) : null,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isCard) ...[
            Text(_slotLabel(context, slot), textAlign: TextAlign.center, style: _stepLabelStyle),
            const SizedBox(height: 4),
          ],
          if (isValid)
            _StepAngles(step: step, flexion: ref.watch(_flexionModeProvider))
          else
            const Text('—', textAlign: TextAlign.center),
        ],
      ),
    );
    if (openId == null || !isValid) return content;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () {
        ref.read(_zoomStepProvider.notifier).state = isZoomed ? null : slot;
        _seek(ref, openId, step.touchdown);
      },
      child: content,
    );
  }
}

/// "L 150° / 130°", a warning when the step is doubtful, and the flexion below.
class _StepAngles extends StatelessWidget {
  final KneeStep step;
  final bool flexion;

  const _StepAngles({required this.step, required this.flexion});

  @override
  Widget build(BuildContext context) {
    final footColor = _footColor(step.foot);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 4,
          runSpacing: 2,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: footColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                _footLabel(context, step.foot),
                style: TextStyle(fontSize: 11, color: footColor),
              ),
            ),
            Text(
              '${_kneeDegrees(step.touchdownDeg, flexion)} / ${_kneeDegrees(step.minDeg, flexion)}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13),
            ),
            if (step.flags.isNotEmpty)
              Tooltip(
                message: [
                  ...step.flags.map((flag) => _kneeFlag(context, flag)),
                  if (step.otherKneeTouchdownDeg != null)
                    context.l10n.reviewOtherKnee(_kneeDegrees(step.otherKneeTouchdownDeg, flexion)),
                ].join('\n'),
                child: const Icon(Icons.warning_amber_rounded, size: 15, color: Colors.orange),
              ),
          ],
        ),
        Text(
          context.l10n.reviewKneeFlexionValue(_degrees(step.flexionDeg)),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, color: Colors.black54),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- continuous curve synced to video

class KneeCurveCard extends ConsumerWidget {
  final String runSessionId;
  final double height;

  const KneeCurveCard({super.key, required this.runSessionId, this.height = 220});

  @override
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trialReviewKneeAnglesProvider(runSessionId));
    final angles = async.value;
    final curveEnd = angles == null ? null : _curveEnd(angles);

    final Widget chart;
    if (angles == null) {
      chart = Center(
        child: async.hasError
            ? Text(context.l10n.reviewKneeReadFailed(async.error.toString()))
            : const CircularProgressIndicator(),
      );
    } else if (curveEnd == null) {
      chart = Center(child: Text(context.l10n.reviewNoKneeAngles));
    } else {
      chart = _KneeCurve(runSessionId: runSessionId, angles: angles, curveEnd: curveEnd);
    }
    return ChartCard(
      title: context.l10n.reviewKneeCurve,
      legend: curveEnd == null ? null : const _KneeCurveLegend(),
      height: height,
      child: chart,
    );
  }

  /// Where the curve stops: the end of the last stance; null when there is nothing to draw.
  static double? _curveEnd(KneeAngles angles) {
    final lastStep = angles.steps.lastOrNull;
    final lastStanceEnd = lastStep?.stanceEnd ?? angles.toeOff ?? lastStep?.touchdown;
    if (angles.t.isEmpty || lastStanceEnd == null || lastStanceEnd.t <= angles.t.first) return null;
    return math.min(angles.t.last, lastStanceEnd.t);
  }
}

class _KneeCurveLegend extends ConsumerWidget {
  const _KneeCurveLegend();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _knee(_leftColor, context.l10n.reviewLeftKnee),
        _knee(_rightColor, context.l10n.reviewRightKnee),
        Text(
          context.l10n.reviewKneeLegend,
          style: const TextStyle(fontSize: 11, color: Colors.black54),
        ),
        if (ref.watch(_zoomStepProvider) != null)
          TextButton(
            onPressed: () => ref.read(_zoomStepProvider.notifier).state = null,
            child: Text(context.l10n.reviewShowAllKneeSteps, style: const TextStyle(fontSize: 12)),
          ),
      ],
    );
  }

  Widget _knee(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      legendDot(color),
      Text(' $label', style: const TextStyle(fontSize: 12)),
    ],
  );
}

/// The curve with a line following the open trial's video.
class _KneeCurve extends ConsumerWidget {
  final String runSessionId;
  final KneeAngles angles;
  final double curveEnd;

  const _KneeCurve({required this.runSessionId, required this.angles, required this.curveEnd});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chart = _KneeCurveData(
      angles: angles,
      curveEnd: curveEnd,
      flexion: ref.watch(_flexionModeProvider),
      zoom: ref.watch(_zoomStepProvider),
      onMomentTapped: (moment) => _seek(ref, runSessionId, moment),
    );
    final controller = ref.watch(trialVideoControllerProvider(runSessionId)).value;
    if (controller == null || controller.managers.isEmpty) {
      return LineChart(chart.build(context, playheadX: null));
    }
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final active = controller.activeIndex;
        return ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: controller.managers[active].controller,
          builder: (context, value, _) => LineChart(
            chart.build(
              context,
              playheadX: angles.xForVideo(active, value.position.inMicroseconds / 1e6),
            ),
            duration: Duration.zero,
          ),
        );
      },
    );
  }
}

/// What the knee curve chart draws.
class _KneeCurveData {
  final KneeAngles angles;
  final double curveEnd;
  final bool flexion;

  /// The slot the chart is zoomed onto; null = all of them.
  final int? zoom;
  final void Function(KneeMoment moment) onMomentTapped;

  _KneeCurveData({
    required this.angles,
    required this.curveEnd,
    required this.flexion,
    required this.zoom,
    required this.onMomentTapped,
  });

  late final List<KneeStep?> _slots = angles.slots;
  late final int _lastSample = angles.t.lastIndexWhere((t) => t <= curveEnd);

  LineChartData build(BuildContext context, {required double? playheadX}) {
    final (minX, maxX) = _timeRange();
    return LineChartData(
      minX: minX,
      maxX: maxX,
      minY: flexion ? 0 : 40,
      maxY: flexion ? 140 : 185,
      clipData: const FlClipData.all(),
      borderData: FlBorderData(show: true),
      gridData: const FlGridData(drawVerticalLine: false, horizontalInterval: 20),
      rangeAnnotations: RangeAnnotations(verticalRangeAnnotations: _stancePhases()),
      extraLinesData: ExtraLinesData(
        verticalLines: [
          ..._touchdownLines(context),
          if (angles.toeOff != null) _toeOffLine(context, angles.toeOff!.t),
          if (playheadX != null && playheadX <= curveEnd)
            VerticalLine(x: playheadX, color: Colors.black87, strokeWidth: 2),
        ],
      ),
      lineBarsData: [
        _kneeLine(angles.left, _leftColor),
        _kneeLine(angles.right, _rightColor),
        _minMarkers(),
      ],
      titlesData: const FlTitlesData(
        topTitles: _noAxis,
        rightTitles: _noAxis,
        bottomTitles: _noAxis,
        leftTitles: _degreeAxis,
      ),
      lineTouchData: _touch(context),
    );
  }

  (double, double) _timeRange() {
    final step = zoom == null ? null : _slots[zoom!];
    final touchdown = step?.touchdown?.t;
    if (touchdown == null) return (angles.t.first, curveEnd);
    final stanceEnd = step?.stanceEnd?.t ?? touchdown + 0.15;
    return (touchdown - 0.08, math.min(curveEnd, stanceEnd + 0.12));
  }

  List<VerticalRangeAnnotation> _stancePhases() => [
    for (final s in _slots)
      if (s?.touchdown != null && s?.stanceEnd != null)
        VerticalRangeAnnotation(
          x1: s!.touchdown!.t,
          x2: math.max(s.stanceEnd!.t, s.touchdown!.t + 0.01),
          color: _footColor(s.foot).withValues(alpha: s.isTakeoff ? 0.16 : 0.09),
        ),
  ];

  List<VerticalLine> _touchdownLines(BuildContext context) => [
    for (final (i, s) in _slots.indexed)
      if (s?.touchdown != null)
        VerticalLine(
          x: s!.touchdown!.t,
          color: _footColor(s.foot).withValues(alpha: 0.6),
          strokeWidth: 1,
          dashArray: [3, 3],
          label: VerticalLineLabel(
            show: true,
            alignment: Alignment.topRight,
            style: TextStyle(fontSize: 10, color: _footColor(s.foot), fontWeight: FontWeight.bold),
            labelResolver: (_) => _touchdownLabel(context, i, s),
          ),
        ),
  ];

  static String _touchdownLabel(BuildContext context, int slot, KneeStep step) {
    final name = step.isTakeoff ? context.l10n.reviewTakeoff : _slotLabel(context, slot);
    return '$name·${_footLabel(context, step.foot)}${step.flags.isNotEmpty ? "⚠" : ""}';
  }

  static VerticalLine _toeOffLine(BuildContext context, double x) => VerticalLine(
    x: x,
    color: Colors.black54,
    strokeWidth: 1,
    dashArray: [6, 3],
    label: VerticalLineLabel(
      show: true,
      alignment: Alignment.bottomLeft,
      style: const TextStyle(fontSize: 10, color: Colors.black54),
      labelResolver: (_) => context.l10n.reviewToeOff,
    ),
  );

  LineChartBarData _kneeLine(List<double?> kneeDeg, Color color) => LineChartBarData(
    spots: [
      for (var i = 0; i <= _lastSample; i++)
        kneeDeg[i] == null ? FlSpot.nullSpot : FlSpot(angles.t[i], _onScale(kneeDeg[i]!, flexion)),
    ],
    color: color,
    barWidth: 2,
    dotData: const FlDotData(show: false),
  );

  LineChartBarData _minMarkers() => LineChartBarData(
    spots: [
      for (final s in _slots)
        if (s?.min != null && s?.minDeg != null && s!.min!.t <= curveEnd)
          FlSpot(s.min!.t, _onScale(s.minDeg!, flexion)),
    ],
    barWidth: 0,
    color: Colors.transparent,
    dotData: FlDotData(
      show: true,
      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
        radius: 4,
        color: Colors.white,
        strokeWidth: 2,
        strokeColor: Colors.black87,
      ),
    ),
  );

  LineTouchData _touch(BuildContext context) => LineTouchData(
    touchSpotThreshold: 400,
    touchTooltipData: LineTouchTooltipData(
      getTooltipItems: (touched) => touched.map((s) {
        if (s.barIndex > 1) return null;
        final isLeft = s.barIndex == 0;
        return LineTooltipItem(
          '${isLeft ? context.l10n.reviewLeftKnee : context.l10n.reviewRightKnee} ${s.y.round()}°',
          TextStyle(color: isLeft ? _leftColor : _rightColor, fontSize: 12),
        );
      }).toList(),
    ),
    touchCallback: (event, response) {
      if (event is! FlTapUpEvent) return;
      final x = response?.lineBarSpots?.firstOrNull?.x;
      if (x != null) onMomentTapped(_momentNearest(x));
    },
  );

  KneeMoment _momentNearest(double x) {
    var best = 0;
    for (var i = 1; i <= _lastSample; i++) {
      if ((angles.t[i] - x).abs() < (angles.t[best] - x).abs()) best = i;
    }
    return KneeMoment(cam: angles.cam[best], videoSec: angles.videoSec[best], t: angles.t[best]);
  }
}
