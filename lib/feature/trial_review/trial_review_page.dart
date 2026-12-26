import 'dart:math' as math;
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/entities/runner_info.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/metrics_panel.dart';
import 'package:frontend/feature/trial_review/widget/trial_history_view.dart';
import 'package:frontend/feature/trial_review/widget/trial_result_strip.dart';
import 'package:frontend/feature/trial_review/widget/triple_video_panel.dart';
import 'package:frontend/feature/trial_review/widget/topdown_review_panel.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:frontend/widget/async_value_widget.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_event_bar.dart';
import 'package:frontend/feature/trial_review/widget/video_shortcuts.dart';

class TrialReviewPage extends ConsumerStatefulWidget {
  const TrialReviewPage({super.key, this.runnerId, this.videoId});

  final String? runnerId;
  final String? videoId;

  @override
  ConsumerState<TrialReviewPage> createState() => _TrialReviewPageState();
}

class _TrialReviewPageState extends ConsumerState<TrialReviewPage> {
  bool _isSidebarExpanded = true;
  final ScrollController _analysisScroll = ScrollController();
  final ScrollController _watchScroll = ScrollController();

  @override
  void dispose() {
    _analysisScroll.dispose();
    _watchScroll.dispose();
    super.dispose();
  }

  void _retryTrialReview() {
    final selectedRunSessionId = ref.read(trialReviewSelectedRunSessionIdProvider);
    final comparisonIds = ref.read(trialReviewComparisonIdsProvider);
    final runSessionIds = <String>{
      if (selectedRunSessionId != null && selectedRunSessionId.isNotEmpty) selectedRunSessionId,
      ...comparisonIds,
    };

    ref.invalidate(runnerProvider);
    final runnerId = ref.read(trialReviewSelectedRunnerIdProvider);
    if (runnerId != null) ref.invalidate(runnerHistoryProvider(runnerId));

    for (final runSessionId in runSessionIds) {
      ref.invalidate(videoInfoProvider(runSessionId));
      ref.invalidate(trialReviewStepsProvider(runSessionId));
      ref.invalidate(trialReviewToePathProvider(runSessionId));
      ref.invalidate(trialReviewComparisonTrailsProvider(runSessionId));
      ref.invalidate(topdownReviewCameraIndicesProvider(runSessionId));
      ref.invalidate(trialVideoControllerProvider(runSessionId));
      ref.invalidate(longJumpResultProvider(runSessionId));
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (widget.runnerId != null && widget.videoId != null) {
        ref.read(trialReviewSelectedRunSessionIdProvider.notifier).state = widget.videoId;
        ref.read(trialReviewSelectedRunnerIdProvider.notifier).state = widget.runnerId;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final runners = ref.watch(runnerProvider);
    final selectedRunnerId = ref.watch(trialReviewSelectedRunnerIdProvider);
    final selectedRunSessionId = ref.watch(trialReviewSelectedRunSessionIdProvider);
    final runnerSelector = AsyncValueWidget(
      value: runners,
      loading: const SizedBox(
        height: 50,
        width: 160,
        child: Center(child: CircularProgressIndicator()),
      ),
      data: (List<RunnerInfo> items) {
        return DropdownButtonHideUnderline(
          child: DropdownButton2<String>(
            isExpanded: false,
            hint: Text(l10n.selectRunner),
            items: items
                .map((item) => DropdownMenuItem<String>(value: item.id, child: Text(item.name)))
                .toList(),
            value: selectedRunnerId,
            onChanged: (value) {
              ref.read(trialReviewSelectedRunnerIdProvider.notifier).state = value;
              ref.read(trialReviewSelectedRunSessionIdProvider.notifier).state = items
                  .firstWhere((item) => item.id == value)
                  .lastVideoId;
            },
            buttonStyleData: ButtonStyleData(
              height: 50,
              width: 200,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black26),
              ),
            ),
          ),
        );
      },
    );
    final runnerControls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        runnerSelector,
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: context.l10n.reviewReload,
          onPressed: _retryTrialReview,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );

    final body = Expanded(
      child: selectedRunSessionId == null || selectedRunSessionId.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  context.l10n.reviewSelectTrialPrompt,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            )
          : Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: VideoShortcuts(
                runSessionId: selectedRunSessionId,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 900;
                    // 1-2 cameras size themselves; 3 stacked cameras need a height -- see
                    // TripleVideoPanel's matching "< 3 cameras" case. Only known once
                    // videoInfoProvider resolves; a fixed height is the safe default until then.
                    final cameraCount = ref
                        .watch(videoInfoProvider(selectedRunSessionId))
                        .value
                        ?.cameraCount;
                    final isCompact = cameraCount != null && cameraCount < 3;
                    final id = selectedRunSessionId;
                    final videoPanel = TripleVideoPanel(
                      key: ValueKey('video-$id'),
                      runSessionId: id,
                    );
                    // Long-jump pieces collapse to nothing for other trials.
                    final eventBar = LongJumpEventBar(
                      key: ValueKey('lj-events-$id'),
                      runSessionId: id,
                    );
                    // Top-down replay is optional and opens in a dialog.
                    final topdown = TopdownReviewPanel(
                      key: ValueKey('topdown-$id'),
                      runSessionId: id,
                    );
                    final longJump = ref.watch(longJumpResultProvider(id));
                    final tabs = availableReviewTabs(longJump);
                    final picked = ref.watch(reviewTabProvider);
                    final tab = tabs.contains(picked) ? picked : tabs.first;
                    final strip = TrialResultStrip(key: ValueKey('strip-$id'), runSessionId: id);
                    final tabBar = SegmentedButton<ReviewTab>(
                      expandedInsets: EdgeInsets.zero,
                      showSelectedIcon: false,
                      segments: [
                        for (final t in tabs) ButtonSegment(value: t, label: Text(t.label(l10n))),
                      ],
                      selected: {tab},
                      onSelectionChanged: (s) {
                        ref.read(reviewTabProvider.notifier).state = s.first;
                        // the next tab starts at its top, not where this one was scrolled to
                        if (_analysisScroll.hasClients) _analysisScroll.jumpTo(0);
                      },
                    );
                    final metricsPanel = MetricsPanel(
                      key: ValueKey('metrics-$id'),
                      runSessionId: id,
                      tab: tab,
                      longJump: longJump,
                    );

                    final watchChildren = <Widget>[eventBar, const SizedBox(height: 8), topdown];
                    // 1-2 cameras size themselves; 3 stacked cameras get most of the column height (at least
                    // 480 px, scrolling below that) so short windows cannot overflow.
                    final watchColumn = LayoutBuilder(
                      builder: (context, box) => Scrollbar(
                        controller: _watchScroll,
                        child: SingleChildScrollView(
                          controller: _watchScroll,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (isCompact)
                                videoPanel
                              else
                                SizedBox(
                                  height: box.maxHeight.isFinite
                                      ? math.max(480.0, box.maxHeight - 72)
                                      : 640,
                                  child: videoPanel,
                                ),
                              ...watchChildren,
                            ],
                          ),
                        ),
                      ),
                    );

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
                                Expanded(flex: 11, child: watchColumn),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 9,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      tabBar,
                                      const SizedBox(height: 12),
                                      Expanded(
                                        child: Scrollbar(
                                          controller: _analysisScroll,
                                          child: SingleChildScrollView(
                                            controller: _analysisScroll,
                                            child: metricsPanel,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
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
                          if (isCompact) videoPanel else SizedBox(height: 480, child: videoPanel),
                          ...watchChildren,
                          const SizedBox(height: 12),
                          tabBar,
                          const SizedBox(height: 12),
                          metricsPanel,
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final sidebarToggle = IconButton(
          icon: Icon(
            _isSidebarExpanded
                ? Icons.keyboard_double_arrow_left
                : Icons.keyboard_double_arrow_right,
          ),
          onPressed: () {
            setState(() => _isSidebarExpanded = !_isSidebarExpanded);
          },
          tooltip: _isSidebarExpanded ? l10n.close : l10n.analysisHistory,
        );

        final header = Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: isWide
              ? Row(children: [sidebarToggle, const SizedBox(width: 4), runnerControls])
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    runnerControls,
                    const SizedBox(height: 8),
                    _buildMobileHistoryTrigger(context, l10n),
                  ],
                ),
        );

        if (!isWide) {
          return Column(children: [header, body]);
        }

        return Column(
          children: [
            header,
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    width: _isSidebarExpanded ? 280 : 0,
                    margin: EdgeInsets.only(
                      left: _isSidebarExpanded ? 12 : 0,
                      right: _isSidebarExpanded ? 4 : 0,
                      bottom: _isSidebarExpanded ? 12 : 0,
                    ),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: _isSidebarExpanded
                          ? Border.all(
                              color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                              width: 1.5,
                            )
                          : null,
                    ),
                    child: SizedBox(
                      width: 280,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 16, top: 16, bottom: 8),
                            child: Text(
                              l10n.analysisHistory,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                          const Expanded(child: TrialHistoryView()),
                        ],
                      ),
                    ),
                  ),
                  body,
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMobileHistoryTrigger(BuildContext context, AppLocalizations l10n) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          showModalBottomSheet(
            context: context,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (context) => Container(
              padding: const EdgeInsets.only(top: 16),
              height: MediaQuery.of(context).size.height * 0.6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(
                      l10n.analysisHistory,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: TrialHistoryView(onSessionSelected: () => Navigator.of(context).pop()),
                  ),
                ],
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.history, size: 18, color: Theme.of(context).primaryColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.analysisHistory,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
              Icon(
                Icons.arrow_drop_down_circle_outlined,
                color: Theme.of(context).primaryColor,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
