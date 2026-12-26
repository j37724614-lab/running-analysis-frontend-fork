import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/entities/runner_info.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/trial_history_view.dart';
import 'package:frontend/feature/trial_review/widget/trial_review_body.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:frontend/widget/async_value_widget.dart';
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
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth >= reviewWideWidth ? _wideLayout(context) : _narrowLayout(),
    );
  }

  Widget _wideLayout(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: _headerPadding,
          child: Row(
            children: [
              IconButton(
                icon: Icon(
                  _isSidebarExpanded
                      ? Icons.keyboard_double_arrow_left
                      : Icons.keyboard_double_arrow_right,
                ),
                onPressed: () => setState(() => _isSidebarExpanded = !_isSidebarExpanded),
                tooltip: _isSidebarExpanded ? context.l10n.close : context.l10n.analysisHistory,
              ),
              const SizedBox(width: 4),
              _RunnerControls(onReload: _retryTrialReview),
            ],
          ),
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HistorySidebar(isExpanded: _isSidebarExpanded),
              const Expanded(child: _OpenTrial()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _narrowLayout() {
    return Column(
      children: [
        Padding(
          padding: _headerPadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _RunnerControls(onReload: _retryTrialReview),
              const SizedBox(height: 8),
              const _HistoryButton(),
            ],
          ),
        ),
        const Expanded(child: _OpenTrial()),
      ],
    );
  }
}

const _headerPadding = EdgeInsets.fromLTRB(12, 8, 12, 8);

/// The runner picker with the reload button.
class _RunnerControls extends StatelessWidget {
  const _RunnerControls({required this.onReload});

  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _RunnerSelector(),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: context.l10n.reviewReload,
          onPressed: onReload,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }
}

class _RunnerSelector extends ConsumerWidget {
  const _RunnerSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedRunnerId = ref.watch(trialReviewSelectedRunnerIdProvider);
    return AsyncValueWidget(
      value: ref.watch(runnerProvider),
      loading: const SizedBox(
        height: 50,
        width: 160,
        child: Center(child: CircularProgressIndicator()),
      ),
      data: (List<RunnerInfo> items) {
        return DropdownButtonHideUnderline(
          child: DropdownButton2<String>(
            isExpanded: false,
            hint: Text(context.l10n.selectRunner),
            items: items
                .map((item) => DropdownMenuItem<String>(value: item.id, child: Text(item.name)))
                .toList(),
            value: selectedRunnerId,
            onChanged: (runnerId) => _openLatestTrial(ref, items, runnerId),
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
  }

  void _openLatestTrial(WidgetRef ref, List<RunnerInfo> runners, String? runnerId) {
    ref.read(trialReviewSelectedRunnerIdProvider.notifier).state = runnerId;
    ref.read(trialReviewSelectedRunSessionIdProvider.notifier).state = runners
        .firstWhere((runner) => runner.id == runnerId)
        .lastVideoId;
  }
}

/// The picked trial, or the note to pick one.
class _OpenTrial extends ConsumerWidget {
  const _OpenTrial();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runSessionId = ref.watch(trialReviewSelectedRunSessionIdProvider);
    if (runSessionId == null || runSessionId.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            context.l10n.reviewSelectTrialPrompt,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: VideoShortcuts(
        runSessionId: runSessionId,
        child: TrialReviewBody(runSessionId: runSessionId),
      ),
    );
  }
}

/// Wide screens: the trial history beside the open trial.
class _HistorySidebar extends StatelessWidget {
  const _HistorySidebar({required this.isExpanded});

  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      width: isExpanded ? 280 : 0,
      margin: EdgeInsets.only(
        left: isExpanded ? 12 : 0,
        right: isExpanded ? 4 : 0,
        bottom: isExpanded ? 12 : 0,
      ),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: isExpanded
            ? Border.all(color: Theme.of(context).primaryColor.withValues(alpha: 0.3), width: 1.5)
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
                context.l10n.analysisHistory,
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
    );
  }
}

/// Narrow screens: opens the trial history in a sheet.
class _HistoryButton extends StatelessWidget {
  const _HistoryButton();

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showHistory(context),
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
                  context.l10n.analysisHistory,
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

  void _showHistory(BuildContext context) {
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
                context.l10n.analysisHistory,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(),
            Expanded(child: TrialHistoryView(onSessionSelected: () => Navigator.of(context).pop())),
          ],
        ),
      ),
    );
  }
}
