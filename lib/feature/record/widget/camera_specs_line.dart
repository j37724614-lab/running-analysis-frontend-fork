import 'package:flutter/material.dart';
import 'package:frontend/feature/record/camera_specs/camera_specs.dart';
import 'package:frontend/utils/locale_provider.dart';

/// A member's actual camera specs in the room list, e.g. "1080p • 60 FPS". When [expectedFps] is
/// given (on the host) and the camera's frame rate differs from it, the line turns red: the
/// analysis uses the chosen FPS as the time axis, so such a video would be timed wrongly.
class CameraSpecsLine extends StatelessWidget {
  const CameraSpecsLine({super.key, required this.specs, this.expectedFps});

  final CameraSpecs specs;
  final int? expectedFps;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fpsText = specs.fps == null ? l10n.cameraFpsNotReported : '${specs.fps} FPS';
    final text = [if (specs.resolutionLabel.isNotEmpty) specs.resolutionLabel, fpsText].join(' • ');
    final isMismatch = expectedFps != null && specs.fpsDiffersFrom(expectedFps!);
    return Text(
      isMismatch ? '$text – ${l10n.cameraFpsMismatch(expectedFps!)}' : text,
      style: TextStyle(
        fontSize: 12,
        color: isMismatch ? Colors.red : Colors.grey[600],
        fontWeight: isMismatch ? FontWeight.bold : null,
      ),
    );
  }
}
