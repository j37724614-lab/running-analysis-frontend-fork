import 'package:fl_chart/fl_chart.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:flutter/material.dart';
import 'package:frontend/entities/step_data.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/chart_card.dart';
import 'package:frontend/feature/trial_review/widget/playback_cursor.dart';

/// ④ Step-length-only comparison across multiple trials, one line per
/// trial, x-axis = each trial's own chronological step rank (last step =
/// on the board). The dashed playback cursor only applies to the currently
/// open trial (`currentRunSessionId`) -- comparison trials have no video
/// playing on this page, so there's nothing for their line to track.
class MultiTrialStepLengthChart extends StatelessWidget {
  final String currentRunSessionId;
  final Map<String, StepsData> trials;
  final Map<String, Color> trialColors;
  final Map<String, String> trialLabels;

  const MultiTrialStepLengthChart({
    super.key,
    required this.currentRunSessionId,
    required this.trials,
    required this.trialColors,
    required this.trialLabels,
  });

  @override
  Widget build(BuildContext context) {
    if (trials.isEmpty) {
      return ChartCard(
        title: context.l10n.reviewCompareStepLength,
        child: Center(child: Text(context.l10n.reviewNoComparableSteps)),
      );
    }

    var maxRank = 1;
    final barsData = <LineChartBarData>[];
    for (final entry in trials.entries) {
      final chronological = runningSteps(entry.value);
      final spots = <FlSpot>[];
      for (final step in chronological) {
        if (step.stepLengthM == null) continue;
        final rank = stepRank(chronological, step.stepIndex);
        if (rank > maxRank) maxRank = rank;
        spots.add(FlSpot(rank.toDouble(), step.stepLengthM!));
      }
      if (spots.isEmpty) continue;
      barsData.add(
        LineChartBarData(
          spots: spots,
          color: trialColors[entry.key] ?? Colors.grey,
          barWidth: entry.key == currentRunSessionId ? 3 : 2,
          dotData: FlDotData(show: true),
        ),
      );
    }

    if (barsData.isEmpty) {
      return ChartCard(
        title: context.l10n.reviewCompareStepLength,
        child: Center(child: Text(context.l10n.reviewNoComparableSteps)),
      );
    }

    final firstLength = barsData.first.spots.first.y;
    final isFlat = barsData.every(
      (bar) => bar.mostBottomSpot.y == firstLength && bar.mostTopSpot.y == firstLength,
    );

    return ChartCard(
      title: context.l10n.reviewCompareStepLengthTitle,
      legend: Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        children: [
          for (final id in trials.keys)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                legendDot(trialColors[id] ?? Colors.grey),
                const SizedBox(width: 4),
                Text(trialLabels[id] ?? id, style: const TextStyle(fontSize: 12)),
              ],
            ),
        ],
      ),
      height: 260,
      child: PlaybackCursor(
        runSessionId: currentRunSessionId,
        data: trials[currentRunSessionId] ?? StepsData(steps: const []),
        builder: (context, stepRank) => LineChart(
          LineChartData(
            minX: 1,
            maxX: maxRank.toDouble(),
            extraLinesData: ExtraLinesData(
              verticalLines: [
                if (stepRank != null)
                  VerticalLine(
                    x: stepRank.toDouble(),
                    color: Colors.black54,
                    strokeWidth: 2,
                    dashArray: [4, 3],
                  ),
              ],
            ),
            lineBarsData: barsData,
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipItems: (spots) => spots.map((spot) {
                  return LineTooltipItem(
                    spot.y.toStringAsFixed(2),
                    TextStyle(
                      color: spot.bar.color ?? Colors.grey,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  );
                }).toList(),
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: 1,
                  getTitlesWidget: (value, meta) =>
                      Text(value.toInt().toString(), style: const TextStyle(fontSize: 11)),
                ),
              ),
              leftTitles: AxisTitles(
                axisNameWidget: Text(
                  context.l10n.reviewStepLengthAxis,
                  style: TextStyle(fontSize: 11),
                ),
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: MediaQuery.textScalerOf(context).scale(48),
                  minIncluded: isFlat,
                  maxIncluded: isFlat,
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    meta: meta,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value.toStringAsFixed(2),
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ),
              ),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: true),
          ),
        ),
      ),
    );
  }
}
