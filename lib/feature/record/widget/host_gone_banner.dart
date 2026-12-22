import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';

/// What a phone is told when its room has had no host for a while.
String hostGoneMessage(RecordState state) => state.status == RecordStatus.recording
    ? '主控手機已離開房間，錄影仍在進行。要停止錄影，請先在其中一台按「取得主控權」。'
    : '主控手機已離開房間。要繼續錄影，請在其中一台按「取得主控權」。';

/// Shown while the room has no host; gone once a host is back or a phone takes control.
class HostGoneBanner extends ConsumerWidget {
  const HostGoneBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recordControllerProvider);
    if (!state.hostGone) return const SizedBox.shrink();
    return Material(
      color: Colors.orange.shade800,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          hostGoneMessage(state),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
