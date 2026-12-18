import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/record_controller.dart';

/// On a camera moved after its anchors were set: they may no longer fit the picture. Set them
/// again, or say they still fit.
class AnchorMovedBanner extends ConsumerWidget {
  const AnchorMovedBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moved = ref.watch(recordControllerProvider.select((s) => s.anchorMovedDegrees));
    final films = ref.watch(recordControllerProvider.select((s) => s.myCameraIndex != null));
    if (moved == null || !films) return const SizedBox.shrink();
    return Material(
      color: Colors.orange.shade800,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '標好錨點後這台被移動了 ${moved.toStringAsFixed(1)}°，請確認錨點。'
                '錨點對不上就重新標；沒問題就按右邊。',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: ref.read(recordControllerProvider.notifier).confirmAnchorsStillFit,
              child: const Text('錨點沒問題'),
            ),
          ],
        ),
      ),
    );
  }
}
