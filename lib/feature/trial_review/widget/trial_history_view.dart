import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/entities/run_session_info.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:frontend/widget/async_value_widget.dart';
import 'package:frontend/feature/playback/shimmer/runner_history_shimmer.dart';
import 'package:frontend/feature/playback/placeholder/runner_history_placeholder.dart';
import 'package:frontend/feature/playback/widget/delete_session_dialog.dart';
import 'package:intl/intl.dart';
import 'package:toastification/toastification.dart';

/// Lets the user browse this runner's past trials and pick which one is
/// shown as the page's primary video + metrics. Mirrors PlaybackPage's
/// `RunnerHistoryView` (same cards, colors, and status badges) so switching
/// between the two review pages feels the same; kept as its own widget
/// because it drives trial_review's own selected-session provider instead
/// of playback's. Distinct from `TrialSelectorView`, which only picks extra
/// trials to overlay on the comparison charts.
class TrialHistoryView extends ConsumerWidget {
  const TrialHistoryView({super.key, this.onSessionSelected});

  final VoidCallback? onSessionSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runnerId = ref.watch(trialReviewSelectedRunnerIdProvider);
    final openSessionId = ref.watch(trialReviewSelectedRunSessionIdProvider);
    if (runnerId == null) return const RunnerHistoryPlaceholder();

    return AsyncValueWidget(
      value: ref.watch(runnerHistoryProvider(runnerId)),
      loading: const RunnerHistoryShimmer(),
      data: (List<RunSessionInfo> sessions) {
        if (sessions.isEmpty) return const _NoHistory();
        return ListView.builder(
          shrinkWrap: true,
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: sessions.length,
          itemBuilder: (_, index) => _HistoryItem(
            session: sessions[index],
            isOpen: sessions[index].runSessionId == openSessionId,
            onOpened: onSessionSelected,
            // with the list's ref: this row may be gone before the server has answered
            onDelete: () => showDeleteRunSessionDialog(
              context: context,
              ref: ref,
              runSessionId: sessions[index].runSessionId,
              runnerId: sessions[index].runnerId,
              selectedSessionIdProvider: trialReviewSelectedRunSessionIdProvider,
            ),
          ),
        );
      },
    );
  }
}

class _NoHistory extends StatelessWidget {
  const _NoHistory();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.history_toggle_off_outlined, size: 32, color: Colors.grey),
            const SizedBox(height: 8),
            Text(
              context.l10n.noHistoryFound,
              style: const TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

/// One trial in the list; tapping opens it on the page.
class _HistoryItem extends ConsumerWidget {
  const _HistoryItem({
    required this.session,
    required this.isOpen,
    required this.onDelete,
    this.onOpened,
  });

  final RunSessionInfo session;
  final bool isOpen;
  final VoidCallback onDelete;
  final VoidCallback? onOpened;

  /// A trial still being analysed cannot be deleted (same rule as playback's delete button).
  bool get _canDelete => session.status == 'done' || session.status == 'failed';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Container(
        decoration: BoxDecoration(
          color: isOpen ? theme.primaryColorDark : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isOpen ? theme.primaryColorDark : theme.primaryColor.withValues(alpha: 0.4),
            width: isOpen ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _open(context, ref),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  _RunnerIcon(isOpen: isOpen),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TrialDetails(session: session, isOpen: isOpen),
                  ),
                  const SizedBox(width: 8),
                  _StatusBadge(session: session, isOpen: isOpen),
                  if (_canDelete) ...[const SizedBox(width: 2), _deleteButton(context)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, WidgetRef ref) {
    if (session.status == 'failed') _showFailure(context);
    ref.read(trialReviewSelectedRunSessionIdProvider.notifier).state = session.runSessionId;
    onOpened?.call();
  }

  void _showFailure(BuildContext context) {
    toastification.show(
      context: context,
      title: Text(
        context.l10n.analysisFailedTitle,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      description: Text(session.errorMessage ?? context.l10n.analysisFailedDescription),
      type: ToastificationType.error,
      style: ToastificationStyle.minimal,
      alignment: Alignment.bottomCenter,
      autoCloseDuration: const Duration(seconds: 8),
    );
  }

  Widget _deleteButton(BuildContext context) {
    return IconButton(
      icon: Icon(Icons.delete_outline, size: 18, color: isOpen ? Colors.white : Colors.redAccent),
      tooltip: context.l10n.deleteSessionConfirmTitle,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      onPressed: onDelete,
    );
  }
}

class _RunnerIcon extends StatelessWidget {
  const _RunnerIcon({required this.isOpen});

  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isOpen
            ? Colors.white.withValues(alpha: 0.15)
            : theme.primaryColor.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.directions_run,
        color: isOpen ? Colors.white : theme.primaryColorDark,
        size: 20,
      ),
    );
  }
}

/// Date, camera count (with the progress while analysing) and the note.
class _TrialDetails extends StatelessWidget {
  const _TrialDetails({required this.session, required this.isOpen});

  final RunSessionInfo session;
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final cameraColor = isOpen ? Colors.white.withValues(alpha: 0.8) : Colors.grey.shade600;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          DateFormat('yyyy-MM-dd HH:mm').format(session.date),
          style: TextStyle(
            fontSize: 14,
            fontWeight: isOpen ? FontWeight.bold : FontWeight.w600,
            color: isOpen ? Colors.white : Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(Icons.videocam_outlined, size: 14, color: cameraColor),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                context.l10n.reviewHistoryCameraCount(session.cameraCount),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: cameraColor),
              ),
            ),
            if (session.status == 'processing') ..._progress(),
          ],
        ),
        if (session.note.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            session.note,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontStyle: FontStyle.italic,
              color: isOpen ? Colors.white.withValues(alpha: 0.7) : Colors.grey.shade500,
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _progress() => [
    const SizedBox(width: 8),
    SizedBox(
      width: 12,
      height: 12,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(isOpen ? Colors.white : Colors.orange.shade700),
      ),
    ),
    const SizedBox(width: 4),
    Text(
      "${session.progress}%",
      style: TextStyle(
        fontSize: 11,
        color: isOpen ? Colors.white.withValues(alpha: 0.9) : Colors.orange.shade700,
        fontWeight: FontWeight.bold,
      ),
    ),
  ];
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.session, required this.isOpen});

  final RunSessionInfo session;
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final (text, background, color) = _statusLook(context.l10n, session);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isOpen ? Colors.white.withValues(alpha: 0.25) : background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isOpen ? Colors.white : color,
        ),
      ),
    );
  }
}

/// The badge's text, background and text colour. Long jump: the outcome itself, so trials compare at
/// a glance.
(String, Color, Color) _statusLook(AppLocalizations l10n, RunSessionInfo session) {
  final distance = session.longJumpDistanceM;
  final metres = distance == null ? null : '${distance.toStringAsFixed(2)} m';
  return switch (session.status) {
    'done' when session.longJumpStatus == 'no_takeoff' => (
      l10n.reviewNoTakeoff,
      Colors.orange.shade50,
      Colors.orange.shade800,
    ),
    'done' when session.longJumpStatus == 'foul' => (
      metres == null ? l10n.reviewFoul : '$metres · ${l10n.reviewFoul}',
      Colors.red.shade50,
      Colors.red.shade800,
    ),
    'done' when session.longJumpStatus == 'jump' && metres != null => (
      metres,
      Colors.green.shade50,
      Colors.green.shade800,
    ),
    'done' => (l10n.statusDone, Colors.green.shade50, Colors.green.shade700),
    'failed' => (l10n.statusFailed, Colors.red.shade50, Colors.red.shade700),
    'processing' => (l10n.statusProcessing, Colors.orange.shade50, Colors.orange.shade700),
    _ => (session.status, Colors.grey.shade100, Colors.grey.shade700),
  };
}
