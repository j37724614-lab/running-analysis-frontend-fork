import 'package:flutter/material.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/utils/locale_provider.dart';

/// This device's upload queue, shown over the camera preview (also in fullscreen):
/// how many videos still wait to be uploaded, or that slow network mode is on.
class UploadQueueBadge extends StatelessWidget {
  const UploadQueueBadge({super.key, required this.state});

  final RecordState state;

  static bool isVisible(RecordState state) =>
      state.pendingQueueCount > 0 ||
      (state.slowNetworkMode && state.analysisMode == AnalysisMode.server);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = state.pendingQueueCount;
    final uploading = state.isUploadingQueue;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: uploading ? const Color(0xFF1E40AF).withValues(alpha: 0.88) : Colors.black54,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (uploading)
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          else
            Icon(
              state.pauseAutoUpload ? Icons.pause_circle_outline : Icons.cloud_queue_rounded,
              color: Colors.amberAccent,
              size: 15,
            ),
          const SizedBox(width: 6),
          Text(
            count > 0
                ? (uploading ? l10n.deviceUploadingBadge(count) : l10n.devicePendingUploads(count))
                : l10n.slowNetworkMode.split('（').first.split(' (').first,
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
