import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Ask, then analyse a failed take again with the videos it has (the server's `reanalyze`).
Future<bool> showReanalyzeRunSessionDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String runSessionId,
  required String runnerId,
}) async {
  final l10n = context.l10n;
  final confirm = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.reanalyzeSessionTitle),
      content: Text(l10n.reanalyzeSessionMessage),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.reanalyzeSession),
        ),
      ],
    ),
  );
  if (confirm != true || !context.mounted) return false;
  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref.read(backendProvider).reanalyzeRunSession(runSessionId);
    ref.invalidate(runnerHistoryProvider(runnerId));
    ref.invalidate(videoInfoProvider(runSessionId));
    messenger.showSnackBar(SnackBar(content: Text(l10n.reanalyzeSessionStarted)));
    return true;
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.reanalyzeSessionFailed('$e'))));
    return false;
  }
}
