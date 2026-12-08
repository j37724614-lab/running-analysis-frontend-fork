import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/record_controller.dart';

/// Shown while this phone sits out a take it joined (or came back to) after the take started.
class SittingOutBanner extends ConsumerWidget {
  const SittingOutBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sittingOut = ref.watch(recordControllerProvider.select((s) => s.sittingOutTake));
    if (!sittingOut) return const SizedBox.shrink();
    return Material(
      color: Colors.blueGrey.shade700,
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          '房間正在錄影，這台這一趟沒有參加',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
