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

String _deg(double? v, bool flexion, {bool isDelta = false}) {
  if (v == null) return '—';
  final shown = (flexion && !isDelta) ? 180 - v : v;
  return '${shown.round()}°';
}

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

/// ③ in the metrics panel: key angles (all selected trials) + curve (open trial).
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
    final metric = ref.watch(_kneeMetricProvider);
    final flexion = ref.watch(_flexionModeProvider);
    final zoom = ref.watch(_zoomStepProvider);

    final trials = <String, KneeAngles>{};
    String? error;
    for (final id in trialIds) {
      final v = ref.watch(trialReviewKneeAnglesProvider(id));
      if (v.value != null) trials[id] = v.value!;
      if (id == runSessionId && v.hasError) error = '${v.error}';
    }

    final hasSteps = trials.values.any((d) => d.steps.isNotEmpty);
    final current = trials[runSessionId];

    final controls = Wrap(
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

    Widget chart = const SizedBox.shrink();
    if (hasSteps) {
      final bars = <LineChartBarData>[];
      final ys = <double>[];
      for (final id in trialIds) {
        final d = trials[id];
        if (d == null) continue;
        final spots = <FlSpot>[];
        final slots = d.slots;
        for (var i = 0; i < kneeSlots; i++) {
          final v = slots[i] == null ? null : _metricValue(slots[i]!, metric);
          if (v == null) continue;
          final y = (flexion && metric != KneeMetric.flexion) ? 180 - v : v;
          spots.add(FlSpot(i.toDouble(), y));
          ys.add(y);
        }
        bars.add(
          LineChartBarData(
            spots: spots,
            color: trialColors[id],
            barWidth: id == runSessionId ? 3 : 2,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, _, _, i) {
                final step = slots[spot.x.round()];
                final warn = step != null && step.flags.isNotEmpty;
                return FlDotCirclePainter(
                  radius: warn ? 6 : 4,
                  color: warn ? Colors.white : trialColors[id]!,
                  strokeWidth: 2,
                  strokeColor: trialColors[id]!,
                );
              },
            ),
          ),
        );
      }
      final lo = ys.isEmpty ? 0.0 : (ys.reduce(math.min) / 10).floor() * 10 - 10.0;
      final hi = ys.isEmpty ? 180.0 : (ys.reduce(math.max) / 10).ceil() * 10 + 10.0;
      chart = SizedBox(
        height: 170,
        child: LineChart(
          LineChartData(
            minX: -0.3,
            maxX: kneeSlots - 0.7,
            minY: math.max(0, lo),
            maxY: hi,
            lineBarsData: bars,
            borderData: FlBorderData(show: true),
            extraLinesData: ExtraLinesData(
              verticalLines: [
                if (zoom != null)
                  VerticalLine(x: zoom.toDouble(), color: Colors.black26, strokeWidth: 18),
              ],
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 36,
                  interval: 20,
                  getTitlesWidget: (v, m) =>
                      Text('${v.round()}°', style: const TextStyle(fontSize: 10)),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: 1,
                  getTitlesWidget: (v, m) {
                    if ((v - v.round()).abs() > 0.01 || v < 0 || v > kneeSlots - 1) {
                      return const SizedBox.shrink();
                    }
                    return Text(
                      _slotLabel(context, v.round()),
                      style: const TextStyle(fontSize: 11),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Keep each step's stance foot, angle pair, and flexion together.
    const stepLabelStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.bold);

    Widget cell(String id, KneeStep? s, int col, {bool showLabel = false}) {
      final style = Theme.of(context).colorScheme;
      final valid = s != null && s.valid;
      final isCurrent = id == runSessionId;
      final selected = isCurrent && zoom == col;
      final body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLabel) ...[
            Text(_slotLabel(context, col), textAlign: TextAlign.center, style: stepLabelStyle),
            const SizedBox(height: 4),
          ],
          if (valid) ...[
            Wrap(
              spacing: 4,
              runSpacing: 2,
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: _footColor(s.foot).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    _footLabel(context, s.foot),
                    style: TextStyle(fontSize: 11, color: _footColor(s.foot)),
                  ),
                ),
                Text(
                  '${_deg(s.touchdownDeg, flexion)} / ${_deg(s.minDeg, flexion)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13),
                ),
                if (s.flags.isNotEmpty)
                  Tooltip(
                    message: [
                      ...s.flags.map((flag) => _kneeFlag(context, flag)),
                      if (s.otherKneeTouchdownDeg != null)
                        context.l10n.reviewOtherKnee(_deg(s.otherKneeTouchdownDeg, flexion)),
                    ].join('\n'),
                    child: const Icon(Icons.warning_amber_rounded, size: 15, color: Colors.orange),
                  ),
              ],
            ),
            Text(
              context.l10n.reviewKneeFlexionValue(_deg(s.flexionDeg, flexion, isDelta: true)),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ] else
            const Text('—', textAlign: TextAlign.center),
        ],
      );
      final content = Container(
        padding: EdgeInsets.symmetric(horizontal: showLabel ? 8 : 0, vertical: showLabel ? 8 : 4),
        decoration: BoxDecoration(
          color: selected ? Colors.amber.withValues(alpha: 0.2) : null,
          border: showLabel ? Border.all(color: style.outlineVariant) : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: body,
      );
      if (!isCurrent || !valid) return content;
      return InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () {
          ref.read(_zoomStepProvider.notifier).state = zoom == col ? null : col;
          _seek(ref, runSessionId, s.touchdown);
        },
        child: content,
      );
    }

    Widget trialLabel(String id) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        legendDot(trialColors[id]!),
        const SizedBox(width: 4),
        Flexible(child: Text(trialLabels[id] ?? id, style: const TextStyle(fontSize: 12))),
      ],
    );

    final readyTrialIds = trialIds.where(trials.containsKey).toList();
    final table = LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(13) / 13;
        if (constraints.maxWidth < 580 * textScale) {
          const gap = 8.0;
          final width = constraints.maxWidth;
          final cellWidth = width >= 280 * textScale ? (width - gap) / 2 : width;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final id in readyTrialIds) ...[
                Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: trialLabel(id)),
                Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (var i = 0; i < kneeSlots; i++)
                      SizedBox(
                        width: cellWidth,
                        child: cell(id, trials[id]!.slots[i], i, showLabel: true),
                      ),
                  ],
                ),
              ],
            ],
          );
        }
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
                      style: stepLabelStyle,
                    ),
                  ),
              ],
            ),
            for (final id in readyTrialIds)
              TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
                    child: trialLabel(id),
                  ),
                  for (var i = 0; i < kneeSlots; i++)
                    Center(child: cell(id, trials[id]!.slots[i], i)),
                ],
              ),
          ],
        );
      },
    );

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
          controls,
          const SizedBox(height: 8),
          if (error != null && current == null)
            Text(
              context.l10n.reviewKneeReadFailed(error.toString()),
              style: const TextStyle(color: Colors.red),
            ),
          if (current == null && error == null) const Center(child: CircularProgressIndicator()),
          if (current != null && !hasSteps) Center(child: Text(context.l10n.reviewNoKneeAngles)),
          if (hasSteps) ...[chart, const SizedBox(height: 8), table],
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
}

// ---------------------------------------------------------------- continuous curve synced to video

class KneeCurveCard extends ConsumerWidget {
  final String runSessionId;
  final double height;

  const KneeCurveCard({super.key, required this.runSessionId, this.height = 220});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trialReviewKneeAnglesProvider(runSessionId));
    final flexion = ref.watch(_flexionModeProvider);
    final zoom = ref.watch(_zoomStepProvider);
    final controller = ref.watch(trialVideoControllerProvider(runSessionId)).value;

    final title = context.l10n.reviewKneeCurve;
    if (async.value == null) {
      return ChartCard(
        title: title,
        height: height,
        child: Center(
          child: async.hasError
              ? Text(context.l10n.reviewKneeReadFailed(async.error.toString()))
              : const CircularProgressIndicator(),
        ),
      );
    }
    final d = async.value!;
    final lastStep = d.steps.lastOrNull;
    final lastStepEnd = lastStep?.stanceEnd ?? d.toeOff ?? lastStep?.touchdown;
    if (d.t.isEmpty || lastStepEnd == null || lastStepEnd.t <= d.t.first) {
      return ChartCard(
        title: title,
        height: height,
        child: Center(child: Text(context.l10n.reviewNoKneeAngles)),
      );
    }

    double y(double v) => flexion ? 180 - v : v;
    final slots = d.slots;
    final curveEnd = math.min(d.t.last, lastStepEnd.t);
    final lastSample = d.t.lastIndexWhere((t) => t <= curveEnd);
    var minX = d.t.first, maxX = curveEnd;
    if (zoom != null && slots[zoom]?.touchdown != null) {
      final s = slots[zoom]!;
      minX = s.touchdown!.t - 0.08;
      maxX = math.min(curveEnd, (s.stanceEnd?.t ?? s.touchdown!.t + 0.15) + 0.12);
    }

    List<FlSpot> spots(List<double?> ys) => [
      for (var i = 0; i <= lastSample; i++)
        ys[i] == null ? FlSpot.nullSpot : FlSpot(d.t[i], y(ys[i]!)),
    ];
    final minMarkers = [
      for (final s in slots)
        if (s?.min != null && s?.minDeg != null && s!.min!.t <= curveEnd)
          FlSpot(s.min!.t, y(s.minDeg!)),
    ];

    LineChartData data(double? playheadX) => LineChartData(
      minX: minX,
      maxX: maxX,
      minY: flexion ? 0 : 40,
      maxY: flexion ? 140 : 185,
      clipData: const FlClipData.all(),
      borderData: FlBorderData(show: true),
      gridData: const FlGridData(drawVerticalLine: false, horizontalInterval: 20),
      rangeAnnotations: RangeAnnotations(
        verticalRangeAnnotations: [
          for (final s in slots)
            if (s?.touchdown != null && s?.stanceEnd != null)
              VerticalRangeAnnotation(
                x1: s!.touchdown!.t,
                x2: math.max(s.stanceEnd!.t, s.touchdown!.t + 0.01),
                color: _footColor(s.foot).withValues(alpha: s.isTakeoff ? 0.16 : 0.09),
              ),
        ],
      ),
      extraLinesData: ExtraLinesData(
        verticalLines: [
          for (final (i, s) in slots.indexed)
            if (s?.touchdown != null)
              VerticalLine(
                x: s!.touchdown!.t,
                color: _footColor(s.foot).withValues(alpha: 0.6),
                strokeWidth: 1,
                dashArray: [3, 3],
                label: VerticalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  style: TextStyle(
                    fontSize: 10,
                    color: _footColor(s.foot),
                    fontWeight: FontWeight.bold,
                  ),
                  labelResolver: (_) =>
                      '${s.isTakeoff ? context.l10n.reviewTakeoff : _slotLabel(context, i)}·${_footLabel(context, s.foot)}${s.flags.isNotEmpty ? "⚠" : ""}',
                ),
              ),
          if (d.toeOff != null)
            VerticalLine(
              x: d.toeOff!.t,
              color: Colors.black54,
              strokeWidth: 1,
              dashArray: [6, 3],
              label: VerticalLineLabel(
                show: true,
                alignment: Alignment.bottomLeft,
                style: const TextStyle(fontSize: 10, color: Colors.black54),
                labelResolver: (_) => context.l10n.reviewToeOff,
              ),
            ),
          if (playheadX != null && playheadX <= curveEnd)
            VerticalLine(x: playheadX, color: Colors.black87, strokeWidth: 2),
        ],
      ),
      lineBarsData: [
        LineChartBarData(
          spots: spots(d.left),
          color: _leftColor,
          barWidth: 2,
          dotData: const FlDotData(show: false),
        ),
        LineChartBarData(
          spots: spots(d.right),
          color: _rightColor,
          barWidth: 2,
          dotData: const FlDotData(show: false),
        ),
        LineChartBarData(
          spots: minMarkers,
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
        ),
      ],
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36,
            interval: 20,
            getTitlesWidget: (v, m) => Text('${v.round()}°', style: const TextStyle(fontSize: 10)),
          ),
        ),
      ),
      lineTouchData: LineTouchData(
        touchSpotThreshold: 400,
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (touched) => touched.map((s) {
            if (s.barIndex > 1) return null;
            return LineTooltipItem(
              '${s.barIndex == 0 ? context.l10n.reviewLeftKnee : context.l10n.reviewRightKnee} ${s.y.round()}°',
              TextStyle(color: s.barIndex == 0 ? _leftColor : _rightColor, fontSize: 12),
            );
          }).toList(),
        ),
        touchCallback: (event, response) {
          if (event is! FlTapUpEvent) return;
          final x = response?.lineBarSpots?.firstOrNull?.x;
          if (x == null) return;
          var best = 0;
          for (var i = 1; i <= lastSample; i++) {
            if ((d.t[i] - x).abs() < (d.t[best] - x).abs()) best = i;
          }
          _seek(
            ref,
            runSessionId,
            KneeMoment(cam: d.cam[best], videoSec: d.videoSec[best], t: d.t[best]),
          );
        },
      ),
    );

    Widget chart;
    if (controller == null || controller.managers.isEmpty) {
      chart = LineChart(data(null));
    } else {
      chart = AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final active = controller.activeIndex;
          return ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: controller.managers[active].controller,
            builder: (context, value, _) => LineChart(
              data(d.xForVideo(active, value.position.inMicroseconds / 1e6)),
              duration: Duration.zero,
            ),
          );
        },
      );
    }

    final legend = Wrap(
      spacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            legendDot(_leftColor),
            Text(' ${context.l10n.reviewLeftKnee}', style: TextStyle(fontSize: 12)),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            legendDot(_rightColor),
            Text(' ${context.l10n.reviewRightKnee}', style: TextStyle(fontSize: 12)),
          ],
        ),
        Text(context.l10n.reviewKneeLegend, style: TextStyle(fontSize: 11, color: Colors.black54)),
        if (zoom != null)
          TextButton(
            onPressed: () => ref.read(_zoomStepProvider.notifier).state = null,
            child: Text(context.l10n.reviewShowAllKneeSteps, style: TextStyle(fontSize: 12)),
          ),
      ],
    );

    return ChartCard(title: title, legend: legend, height: height, child: chart);
  }
}
