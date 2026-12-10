// Knee-angle card for the last 3 approach steps (trial review, metrics panel). Layout chosen 2026-12-01
// from a 3-variant prototype: "B -- 合併一卡" (A: separate cards, C: timeline strip under the video were dropped).
//
// One card: key angles per step for every selected trial (touchdown / min / flexion of the stance knee) on top,
// and below it the continuous knee curve of the open trial with stance bands, synced to the video. Tapping a
// step in the table zooms the curve onto that step and seeks the video to its touchdown.
//
// Data: GET /run_session/{id}/knee_last3_prototype (backend routes/prototype_knee_last3.py) -- still the
// prototype endpoint; to be rewritten properly (endpoint name, entity, tests) before it is final.
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/chart_card.dart';
import 'package:frontend/utils/api.dart';
import 'package:frontend/utils/net_utils.dart';
import 'package:video_player/video_player.dart';

// ---------------------------------------------------------------- state

enum KneeMetric { touchdown, min, flexion }

final _kneeMetricProvider = StateProvider<KneeMetric>((ref) => KneeMetric.touchdown);

/// false: knee angle as the pipeline outputs it (180 = straight). true: flexion angle (0 = straight).
final _flexionModeProvider = StateProvider<bool>((ref) => false);

/// Variant B: which step (0..2) C is zoomed onto; null = all three.
final _zoomStepProvider = StateProvider<int?>((ref) => null);

// ---------------------------------------------------------------- data

class KneeLoc {
  final int cam;
  final double videoSec;
  final double t;
  KneeLoc(this.cam, this.videoSec, this.t);
  static KneeLoc? fromJson(dynamic j) =>
      j == null ? null : KneeLoc(j['cam'] as int, (j['videoSec'] as num).toDouble(), (j['t'] as num).toDouble());
}

class KneeStep {
  final String label;
  final String foot;
  final bool isTakeoff;
  final bool valid;
  final KneeLoc? touchdown, stanceEnd, min;
  final double? tdDeg, minDeg, flexDeg, otherTdDeg;
  final String? stanceEndRule;
  final List<String> flags;

  KneeStep.fromJson(Map<String, dynamic> j)
    : label = j['label'] as String,
      foot = j['foot'] as String,
      isTakeoff = j['isTakeoff'] as bool? ?? false,
      valid = j['valid'] as bool? ?? false,
      touchdown = KneeLoc.fromJson(j['touchdown']),
      stanceEnd = KneeLoc.fromJson(j['stanceEnd']),
      min = KneeLoc.fromJson(j['min']),
      tdDeg = (j['kneeTouchdownDeg'] as num?)?.toDouble(),
      minDeg = (j['kneeMinDeg'] as num?)?.toDouble(),
      flexDeg = (j['kneeFlexionDeg'] as num?)?.toDouble(),
      otherTdDeg = (j['otherKneeTouchdownDeg'] as num?)?.toDouble(),
      stanceEndRule = j['stanceEndRule'] as String?,
      flags = ((j['flags'] as List?) ?? const []).cast<String>();

  String get footZh => foot == 'left' ? '左' : '右';
  String get shortLabel => isTakeoff ? '起跳步' : label.replaceAll('倒數', '倒');

  double? metric(KneeMetric m) => switch (m) {
    KneeMetric.touchdown => tdDeg,
    KneeMetric.min => minDeg,
    KneeMetric.flexion => flexDeg,
  };
}

const int kneeSlots = 4;
const List<String> kneeSlotLabels = ['倒數第四步', '倒數第三步', '倒數第二步', '起跳步'];

class KneeLast3 {
  final String stanceRule;
  final KneeLoc? toeOff;
  final List<KneeStep> steps;
  final List<double> t, videoSec;
  final List<int> cam;
  final List<double?> left, right;

  KneeLast3.fromJson(Map<String, dynamic> j)
    : stanceRule = j['stanceRule'] as String? ?? '',
      toeOff = KneeLoc.fromJson(j['toeOff']),
      steps = (j['steps'] as List).map((e) => KneeStep.fromJson(e as Map<String, dynamic>)).toList(),
      t = (j['curve']['t'] as List).map((e) => (e as num).toDouble()).toList(),
      videoSec = (j['curve']['videoSec'] as List).map((e) => (e as num).toDouble()).toList(),
      cam = (j['curve']['cam'] as List).map((e) => e as int).toList(),
      left = (j['curve']['left'] as List).map((e) => (e as num?)?.toDouble()).toList(),
      right = (j['curve']['right'] as List).map((e) => (e as num?)?.toDouble()).toList();

  /// Steps padded at the front to exactly [kneeSlots] slots [4th-last, 3rd-last, 2nd-last, take-off]
  /// (the last three strides = four touchdowns, the board step included).
  List<KneeStep?> get slots {
    final last = steps.length > kneeSlots ? steps.sublist(steps.length - kneeSlots) : steps;
    return List<KneeStep?>.filled(kneeSlots - last.length, null) + last;
  }

  /// Stitched-timeline x of the current video position, or null if it is outside the curve.
  double? xForVideo(int activeCam, double posSec) {
    int? best;
    var bestDiff = double.infinity;
    for (var i = 0; i < t.length; i++) {
      if (cam[i] != activeCam) continue;
      final d = (videoSec[i] - posSec).abs();
      if (d < bestDiff) {
        bestDiff = d;
        best = i;
      }
    }
    return (best == null || bestDiff > 0.05) ? null : t[best];
  }
}

final kneeLast3Provider = FutureProvider.autoDispose.family<KneeLast3, String>((ref, runSessionId) async {
  final json = await NetUtils().reqeustData('${API.baseUrl}/run_session/$runSessionId/knee_last3_prototype');
  return KneeLast3.fromJson(json as Map<String, dynamic>);
});

String _deg(double? v, bool flexion, {bool isDelta = false}) {
  if (v == null) return '—';
  final shown = (flexion && !isDelta) ? 180 - v : v;
  return '${shown.round()}°';
}

String _metricName(KneeMetric m, bool flexion) => switch (m) {
  KneeMetric.touchdown => flexion ? '著地屈曲' : '著地膝角',
  KneeMetric.min => flexion ? '最大屈曲' : '最小膝角',
  KneeMetric.flexion => '屈曲量',
};

const _leftColor = Color(0xFF1E88E5);
const _rightColor = Color(0xFFE53935);
Color _footColor(String foot) => foot == 'left' ? _leftColor : _rightColor;

void _seek(WidgetRef ref, String runSessionId, KneeLoc? loc) {
  final controller = ref.read(trialVideoControllerProvider(runSessionId)).value;
  if (controller == null || loc == null) return;
  controller.seekTo(loc.cam, Duration(microseconds: (loc.videoSec * 1e6).round()));
}

// ---------------------------------------------------------------- the card the metrics panel mounts

/// ③ in the metrics panel: key angles (all selected trials) + zoomable curve (open trial).
class KneeLast3Panel extends StatelessWidget {
  final String runSessionId;
  final List<String> trialIds;
  final Map<String, Color> trialColors;
  final Map<String, String> trialLabels;

  const KneeLast3Panel({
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
          selectable: true,
        ),
        const SizedBox(height: 8),
        KneeCurveCard(runSessionId: runSessionId, height: 200, zoomable: true),
      ],
    );
  }
}

// ---------------------------------------------------------------- A: key angles per step

class KneeKeyAnglesCard extends ConsumerWidget {
  final String runSessionId;
  final List<String> trialIds;
  final Map<String, Color> trialColors;
  final Map<String, String> trialLabels;
  final bool showChart;
  final bool selectable;

  const KneeKeyAnglesCard({
    super.key,
    required this.runSessionId,
    required this.trialIds,
    required this.trialColors,
    required this.trialLabels,
    this.showChart = true,
    this.selectable = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metric = ref.watch(_kneeMetricProvider);
    final flexion = ref.watch(_flexionModeProvider);
    final zoom = ref.watch(_zoomStepProvider);

    final trials = <String, KneeLast3>{};
    String? error;
    for (final id in trialIds) {
      final v = ref.watch(kneeLast3Provider(id));
      if (v.value != null) trials[id] = v.value!;
      if (id == runSessionId && v.hasError) error = '${v.error}';
    }

    final controls = Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (showChart)
          SegmentedButton<KneeMetric>(
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            showSelectedIcon: false,
            segments: [
              for (final m in KneeMetric.values)
                ButtonSegment(
                  value: m,
                  label: Text(_metricName(m, flexion), style: const TextStyle(fontSize: 12)),
                ),
            ],
            selected: {metric},
            onSelectionChanged: (s) => ref.read(_kneeMetricProvider.notifier).state = s.first,
          ),
        FilterChip(
          label: Text(flexion ? '屈曲角（0°=伸直）' : '膝角（180°=伸直）', style: const TextStyle(fontSize: 12)),
          selected: flexion,
          onSelected: (v) => ref.read(_flexionModeProvider.notifier).state = v,
        ),
      ],
    );

    Widget chart = const SizedBox.shrink();
    if (showChart && trials.isNotEmpty) {
      final bars = <LineChartBarData>[];
      final ys = <double>[];
      for (final id in trialIds) {
        final d = trials[id];
        if (d == null) continue;
        final spots = <FlSpot>[];
        final slots = d.slots;
        for (var i = 0; i < kneeSlots; i++) {
          final v = slots[i]?.metric(metric);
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
                if (zoom != null) VerticalLine(x: zoom.toDouble(), color: Colors.black26, strokeWidth: 18),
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
                  getTitlesWidget: (v, m) => Text('${v.round()}°', style: const TextStyle(fontSize: 10)),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: 1,
                  getTitlesWidget: (v, m) {
                    if ((v - v.round()).abs() > 0.01 || v < 0 || v > kneeSlots - 1) return const SizedBox.shrink();
                    return Text(kneeSlotLabels[v.round()], style: const TextStyle(fontSize: 11));
                  },
                ),
              ),
            ),
          ),
        ),
      );
    }

    // table: one row per trial, one column per step; "著地 / 最小 (屈曲量)" + stance foot
    Widget cell(String id, KneeStep? s, int col) {
      if (s == null || !s.valid) return const Text('—', textAlign: TextAlign.center);
      final isCurrent = id == runSessionId;
      final selected = selectable && isCurrent && zoom == col;
      final body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: _footColor(s.foot).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(s.footZh, style: TextStyle(fontSize: 11, color: _footColor(s.foot))),
              ),
              const SizedBox(width: 4),
              Text('${_deg(s.tdDeg, flexion)} / ${_deg(s.minDeg, flexion)}', style: const TextStyle(fontSize: 13)),
              if (s.flags.isNotEmpty)
                Tooltip(
                  message: [...s.flags, if (s.otherTdDeg != null) '另一腳著地膝角 ${_deg(s.otherTdDeg, flexion)}'].join('\n'),
                  child: const Padding(
                    padding: EdgeInsets.only(left: 2),
                    child: Icon(Icons.warning_amber_rounded, size: 15, color: Colors.orange),
                  ),
                ),
            ],
          ),
          Text(
            '屈曲量 ${_deg(s.flexDeg, flexion, isDelta: true)}',
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
        ],
      );
      if (!isCurrent) return body;
      return InkWell(
        onTap: () {
          if (selectable) ref.read(_zoomStepProvider.notifier).state = zoom == col ? null : col;
          _seek(ref, runSessionId, s.touchdown);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: selected
              ? BoxDecoration(color: Colors.amber.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(6))
              : null,
          child: body,
        ),
      );
    }

    final table = Table(
      columnWidths: const {0: IntrinsicColumnWidth()},
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          children: [
            const SizedBox.shrink(),
            for (final label in kneeSlotLabels)
              Center(
                child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        for (final id in trialIds)
          if (trials[id] != null)
            TableRow(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      legendDot(trialColors[id]!),
                      const SizedBox(width: 4),
                      Text(trialLabels[id] ?? id, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
                for (var i = 0; i < kneeSlots; i++) Center(child: cell(id, trials[id]!.slots[i], i)),
              ],
            ),
      ],
    );

    final current = trials[runSessionId];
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
            showChart ? '③ 最後三步膝角（3D，支撐腳）' : '③ 最後三步膝角（多次試跳）',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 6),
          controls,
          const SizedBox(height: 8),
          if (error != null && current == null) Text('讀取失敗：$error', style: const TextStyle(color: Colors.red)),
          if (current == null && error == null) const Center(child: CircularProgressIndicator()),
          chart,
          if (trials.isNotEmpty) ...[const SizedBox(height: 8), table],
          const SizedBox(height: 6),
          Text(
            '格式：著地 / ${flexion ? "最大屈曲" : "最小"}（支撐期內）。'
            '${selectable ? "點目前試跳的格子＝放大下方曲線並跳到該步著地。" : "點目前試跳的格子＝影片跳到該步著地。"}'
            ' ⚠ = 可能左右腳錯置或互換。支撐期：起跳步到離板；其他步取步週期前 50%。',
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- C: continuous curve synced to video

class KneeCurveCard extends ConsumerWidget {
  final String runSessionId;
  final double height;
  final bool timelineStrip; // variant C: slim, values written into the step labels
  final bool zoomable; // variant B: follows _zoomStepProvider

  const KneeCurveCard({
    super.key,
    required this.runSessionId,
    this.height = 220,
    this.timelineStrip = false,
    this.zoomable = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(kneeLast3Provider(runSessionId));
    final flexion = ref.watch(_flexionModeProvider);
    final zoom = zoomable ? ref.watch(_zoomStepProvider) : null;
    final controller = ref.watch(trialVideoControllerProvider(runSessionId)).value;

    final title = timelineStrip ? '最後三步膝角時間軸（點一下跳到該幀）' : '最後三步膝角曲線（點曲線跳到該幀）';
    if (async.value == null) {
      return ChartCard(
        title: title,
        height: height,
        child: Center(child: async.hasError ? Text('讀取失敗：${async.error}') : const CircularProgressIndicator()),
      );
    }
    final d = async.value!;
    final lastStep = d.steps.lastOrNull;
    final lastStepEnd = lastStep?.stanceEnd ?? d.toeOff ?? lastStep?.touchdown;
    if (d.t.isEmpty || lastStepEnd == null || lastStepEnd.t <= d.t.first) {
      return ChartCard(
        title: title,
        height: height,
        child: const Center(child: Text('沒有膝角資料')),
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
      for (var i = 0; i <= lastSample; i++) ys[i] == null ? FlSpot.nullSpot : FlSpot(d.t[i], y(ys[i]!)),
    ];
    final minMarkers = [
      for (final s in slots)
        if (s?.min != null && s?.minDeg != null && s!.min!.t <= curveEnd) FlSpot(s.min!.t, y(s.minDeg!)),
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
          for (final s in slots)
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
                  labelResolver: (_) => timelineStrip
                      ? '${s.shortLabel}·${s.footZh}${s.flags.isNotEmpty ? "⚠" : ""}\n'
                            '${_deg(s.tdDeg, flexion)}/${_deg(s.minDeg, flexion)}'
                      : '${s.shortLabel}·${s.footZh}${s.flags.isNotEmpty ? "⚠" : ""}',
                ),
              ),
          if (d.toeOff != null)
            VerticalLine(
              x: d.toeOff!.t,
              color: Colors.black54,
              strokeWidth: 1,
              dashArray: [6, 3],
              label: VerticalLineLabel(
                show: !timelineStrip,
                alignment: Alignment.bottomLeft,
                style: const TextStyle(fontSize: 10, color: Colors.black54),
                labelResolver: (_) => '離板',
              ),
            ),
          if (playheadX != null && playheadX <= curveEnd)
            VerticalLine(x: playheadX, color: Colors.black87, strokeWidth: 2),
        ],
      ),
      lineBarsData: [
        LineChartBarData(spots: spots(d.left), color: _leftColor, barWidth: 2, dotData: const FlDotData(show: false)),
        LineChartBarData(spots: spots(d.right), color: _rightColor, barWidth: 2, dotData: const FlDotData(show: false)),
        LineChartBarData(
          spots: minMarkers,
          barWidth: 0,
          color: Colors.transparent,
          dotData: FlDotData(
            show: true,
            getDotPainter: (_, _, _, _) =>
                FlDotCirclePainter(radius: 4, color: Colors.white, strokeWidth: 2, strokeColor: Colors.black87),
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
            interval: timelineStrip ? 40 : 20,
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
              '${s.barIndex == 0 ? "左膝" : "右膝"} ${s.y.round()}°',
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
          _seek(ref, runSessionId, KneeLoc(d.cam[best], d.videoSec[best], d.t[best]));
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
            builder: (context, value, _) =>
                LineChart(data(d.xForVideo(active, value.position.inMicroseconds / 1e6)), duration: Duration.zero),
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
            const Text(' 左膝', style: TextStyle(fontSize: 12)),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            legendDot(_rightColor),
            const Text(' 右膝', style: TextStyle(fontSize: 12)),
          ],
        ),
        const Text('色塊＝支撐期（顏色＝支撐腳） ○＝支撐期最小膝角 黑線＝影片目前位置', style: TextStyle(fontSize: 11, color: Colors.black54)),
        if (zoom != null)
          TextButton(
            onPressed: () => ref.read(_zoomStepProvider.notifier).state = null,
            child: const Text('顯示全部三步', style: TextStyle(fontSize: 12)),
          ),
      ],
    );

    return ChartCard(title: title, legend: legend, height: height, child: chart);
  }
}
