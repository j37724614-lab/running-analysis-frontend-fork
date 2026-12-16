import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/guide/guide_steps_factory.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Lets another phone request control or take it when no host remains.
class ControlRequestButton extends ConsumerWidget {
  const ControlRequestButton({super.key, required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = state.isWaitingForControlApproval;
    return ElevatedButton.icon(
      key: GuideKeys.recordRequestControlKey,
      icon: waiting
          ? const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black54),
            )
          : const Icon(Icons.swap_horizontal_circle_outlined, size: 16),
      style: ElevatedButton.styleFrom(
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.black,
        minimumSize: const Size(200, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: waiting ? null : ref.read(recordControllerProvider.notifier).requestControl,
      label: Text(
        waiting
            ? context.l10n.waitingForControlApproval
            : state.members.any((member) => member.isMaster)
            ? context.l10n.requestControl
            : context.l10n.takeControl,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}
