import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_event_bar.dart';
import 'package:frontend/feature/trial_review/widget/metrics_panel.dart';
import 'package:frontend/feature/trial_review/widget/topdown_review_panel.dart';
import 'package:frontend/feature/trial_review/widget/trial_result_strip.dart';
import 'package:frontend/feature/trial_review/widget/triple_video_panel.dart';
import 'package:frontend/utils/locale_provider.dart';

/// From this width on, the page puts its parts side by side.
const double reviewWideWidth = 900;

/// The open trial: its result on top, then the videos and the analysis tabs, side by side on a wide
/// screen and in one scroll on a narrow one.
class TrialReviewBody extends StatelessWidget {
  const TrialReviewBody({super.key, required this.runSessionId});

  final String runSessionId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= reviewWideWidth;
        final strip = TrialResultStrip(
          key: ValueKey('strip-$runSessionId'),
          runSessionId: runSessionId,
        );
        final watch = _WatchColumn(runSessionId: runSessionId, scrolls: isWide);
        final analysis = _AnalysisColumn(runSessionId: runSessionId, scrolls: isWide);
        if (isWide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              strip,
              const SizedBox(height: 12),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 11, child: watch),
                    const SizedBox(width: 16),
                    Expanded(flex: 9, child: analysis),
                  ],
                ),
              ),
            ],
          );
        }
        // Narrow screens: one scroll, the result first.
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              strip,
              const SizedBox(height: 12),
              watch,
              const SizedBox(height: 12),
              analysis,
            ],
          ),
        );
      },
    );
  }
}

/// The videos with what steers them. [scrolls]: in a column of its own.
class _WatchColumn extends StatefulWidget {
  const _WatchColumn({required this.runSessionId, required this.scrolls});

  final String runSessionId;
  final bool scrolls;

  @override
  State<_WatchColumn> createState() => _WatchColumnState();
}

class _WatchColumnState extends State<_WatchColumn> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.runSessionId;
    if (!widget.scrolls) return _VideosAndControls(runSessionId: id, videoHeight: 480);
    return LayoutBuilder(
      builder: (context, box) => Scrollbar(
        controller: _scroll,
        child: SingleChildScrollView(
          controller: _scroll,
          // Most of the column height, at least 480 px (scrolling below that), so short windows
          // cannot overflow.
          child: _VideosAndControls(
            runSessionId: id,
            videoHeight: box.maxHeight.isFinite ? math.max(480.0, box.maxHeight - 72) : 640,
          ),
        ),
      ),
    );
  }
}

class _VideosAndControls extends ConsumerWidget {
  const _VideosAndControls({required this.runSessionId, required this.videoHeight});

  final String runSessionId;

  /// For 3 stacked cameras; 1-2 cameras size themselves.
  final double videoHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = runSessionId;
    // See TripleVideoPanel's matching "< 3 cameras" case. Only known once videoInfoProvider
    // resolves; a fixed height is the safe default until then.
    final cameraCount = ref.watch(videoInfoProvider(id)).value?.cameraCount;
    final sizesItself = cameraCount != null && cameraCount < 3;
    final videos = TripleVideoPanel(key: ValueKey('video-$id'), runSessionId: id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sizesItself) videos else SizedBox(height: videoHeight, child: videos),
        // Long-jump pieces collapse to nothing for other trials.
        LongJumpEventBar(key: ValueKey('lj-events-$id'), runSessionId: id),
        const SizedBox(height: 8),
        // Top-down replay is optional and opens in a dialog.
        TopdownReviewPanel(key: ValueKey('topdown-$id'), runSessionId: id),
      ],
    );
  }
}

/// The analysis tabs with the picked one below. [scrolls]: in a column of its own.
class _AnalysisColumn extends ConsumerStatefulWidget {
  const _AnalysisColumn({required this.runSessionId, required this.scrolls});

  final String runSessionId;
  final bool scrolls;

  @override
  ConsumerState<_AnalysisColumn> createState() => _AnalysisColumnState();
}

class _AnalysisColumnState extends ConsumerState<_AnalysisColumn> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _openTab(ReviewTab tab) {
    ref.read(reviewTabProvider.notifier).state = tab;
    // the next tab starts at its top, not where this one was scrolled to
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.runSessionId;
    final longJump = ref.watch(longJumpResultProvider(id));
    final tabs = availableReviewTabs(longJump);
    final picked = ref.watch(reviewTabProvider);
    final tab = tabs.contains(picked) ? picked : tabs.first;
    final metrics = MetricsPanel(
      key: ValueKey('metrics-$id'),
      runSessionId: id,
      tab: tab,
      longJump: longJump,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<ReviewTab>(
          expandedInsets: EdgeInsets.zero,
          showSelectedIcon: false,
          segments: [
            for (final t in tabs) ButtonSegment(value: t, label: Text(t.label(context.l10n))),
          ],
          selected: {tab},
          onSelectionChanged: (selection) => _openTab(selection.first),
        ),
        const SizedBox(height: 12),
        if (widget.scrolls)
          Expanded(
            child: Scrollbar(
              controller: _scroll,
              child: SingleChildScrollView(controller: _scroll, child: metrics),
            ),
          )
        else
          metrics,
      ],
    );
  }
}
