import 'package:flutter/material.dart';
import 'package:frontend/utils/locale_provider.dart';

/// "Camera 2", in red with a remark when another phone has the same position.
class CameraPositionLabel extends StatelessWidget {
  const CameraPositionLabel({super.key, required this.cameraIndex, required this.isDuplicated});

  final int cameraIndex;
  final bool isDuplicated;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = '${l10n.camera} ${cameraIndex + 1}';
    return Text(
      isDuplicated ? '$name (${l10n.duplicateCameraPosition})' : name,
      style: isDuplicated ? const TextStyle(color: Colors.red, fontWeight: FontWeight.bold) : null,
    );
  }
}

/// Asks to change the camera position: another phone has the same one.
class DuplicatePositionWarning extends StatelessWidget {
  const DuplicatePositionWarning({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.error_outline, color: Colors.red, size: 16),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            context.l10n.duplicateCameraPositionWarning,
            style: const TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
