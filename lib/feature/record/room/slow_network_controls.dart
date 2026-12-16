import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The host's slow-network switch, pause choice, and upload notification.
class SlowNetworkControls extends ConsumerWidget {
  const SlowNetworkControls({super.key, required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final slow = state.slowNetworkMode;
    final anyPending =
        state.pendingQueueCount > 0 || state.members.any((member) => member.pendingUploadCount > 0);
    final controller = ref.read(recordControllerProvider.notifier);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: slow ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: slow ? const Color(0xFF60A5FA) : Colors.grey.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.cloud_queue_rounded,
                size: 20,
                color: slow ? const Color(0xFF1D4ED8) : Colors.black54,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.slowNetworkMode,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: slow ? const Color(0xFF1E3A8A) : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.slowNetworkModeDesc,
                      style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              Switch(
                value: slow,
                onChanged: (enabled) => controller.setSlowNetworkMode(slowNetworkMode: enabled),
              ),
            ],
          ),
          if (slow) ...[
            const Divider(height: 16),
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: state.pauseAutoUpload,
              onChanged: (paused) =>
                  controller.setSlowNetworkMode(pauseAutoUpload: paused ?? false),
              title: Text(
                l10n.pauseAutoUploadToggle,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E3A8A),
                ),
              ),
            ),
          ],
          if (anyPending) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D4ED8),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: controller.triggerRoomQueueUpload,
                icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                label: Text(
                  l10n.notifyAllDevicesUpload,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Indicates that server analysis is currently using slow-network mode.
class SlowNetworkBadge extends StatelessWidget {
  const SlowNetworkBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF93C5FD)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_queue_rounded, size: 18, color: Color(0xFF1D4ED8)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.slowNetworkModeActiveBadge,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF1E3A8A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
