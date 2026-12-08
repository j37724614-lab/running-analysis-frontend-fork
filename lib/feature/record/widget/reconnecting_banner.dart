import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/record_controller.dart';

/// Shown while the connection to the room has dropped and the phone is rejoining it by itself.
class ReconnectingBanner extends ConsumerWidget {
  const ReconnectingBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isReconnecting = ref.watch(recordControllerProvider.select((s) => s.isReconnecting));
    if (!isReconnecting) return const SizedBox.shrink();
    return Material(
      color: Colors.orange.shade800,
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                '連線中斷，正在自動重新連線…',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
