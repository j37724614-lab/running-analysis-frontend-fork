import 'package:fl_chart/fl_chart.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:flutter/material.dart';
import 'package:frontend/entities/step_data.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/chart_card.dart';
import 'package:frontend/feature/trial_review/widget/playback_cursor.dart';

/// Step length and step frequency, one chart each on its own scale, x-axis = chronological step rank
/// (last step = on the board). A dashed vertical line tracks whichever step rank the CAM1-3 playback is
/// currently at (see PlaybackCursor).
class StepLengthFrequencyChart extends StatelessWidget {
  final String runSessionId;
  final StepsData data;

  /// Mentioned with the step lengths; null when it is shown elsewhere or was not measured.
  final double? avgStepLengthM;

  const StepLengthFrequencyChart({
    super.key,
    required this.runSessionId,
    required this.data,
    this.avgStepLengthM,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final chronological = runningSteps(data);
    final hasLength = chronological.any((step) => step.stepLengthM != null);
    final hasCadence = chronological.any((step) => step.cadenceSpm != null);
    if (!hasLength && !hasCadence) {
      return ChartCard(
        title: l10n.reviewStepLengthCadence,
        child: Center(child: Text(l10n.reviewNoStepData)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasLength)
          _chart(
            context,
            title: l10n.reviewStepLengthAxis,
            hint: [
              if (avgStepLengthM != null)
                '${l10n.reviewAvgStepLength} ${avgStepLengthM!.toStringAsFixed(2)} m',
              l10n.reviewStepOrderHint,
            ].join('　·　'),
            steps: chronological,
            valueOf: (step) => step.stepLengthM,
            decimals: 2,
            color: Theme.of(context).primaryColorDark,
          ),
        if (hasLength && hasCadence) const SizedBox(height: 12),
        if (hasCadence)
          _chart(
            context,
            title: l10n.reviewCadenceAxis,
            hint: l10n.reviewStepOrderHint,
            steps: chronological,
            valueOf: (step) => step.cadenceSpm,
            decimals: 0,
            color: Colors.orange.shade800,
          ),
      ],
    );
  }

  Widget _chart(
    BuildContext context, {
    required String title,
    required String hint,
    required List<StepSample> steps,
    required double? Function(StepSample) valueOf,
    required int decimals,
    required Color color,
  }) {
    // x = the step's rank among all steps (the numbering PlaybackCursor uses), not its place among the
    // measured ones: the first step never has a length or cadence but still takes a rank.
    final spots = [
      for (final step in steps)
        if (valueOf(step) != null)
          FlSpot(stepRank(steps, step.stepIndex).toDouble(), valueOf(step)!),
    ];
    final isFlat = spots.every((spot) => spot.y == spots.first.y);
    return ChartCard(
      title: title,
      height: 180,
      legend: Text(hint, style: const TextStyle(fontSize: 12, color: Colors.black54)),
      child: PlaybackCursor(
        runSessionId: runSessionId,
        data: data,
        builder: (context, stepRank) => LineChart(
          LineChartData(
            minX: 1,
            maxX: steps.length.toDouble(),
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
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipItems: (touched) => [
                  for (final spot in touched)
                    LineTooltipItem(
                      spot.y.toStringAsFixed(2),
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                ],
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                color: color,
                barWidth: 3,
                dotData: FlDotData(show: true),
              ),
            ],
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: 1,
                  getTitlesWidget: (value, meta) =>
                      Text(value.toInt().toString(), style: const TextStyle(fontSize: 11)),
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: MediaQuery.textScalerOf(context).scale(44),
                  // the ends of the range would print over the round ticks next to them
                  minIncluded: isFlat,
                  maxIncluded: isFlat,
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    meta: meta,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value.toStringAsFixed(decimals),
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            borderData: FlBorderData(show: true),
          ),
        ),
      ),
    );
  }
}
