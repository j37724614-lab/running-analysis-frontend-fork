import 'package:flutter/material.dart';
import 'package:frontend/feature/anchor/pit_camera.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The long-jump role of camera [cameraIndex] in this room, from the room's camera count.
LongJumpCameraRole? cameraRoleInRoom(RecordState state, int? cameraIndex) => longJumpCameraRole(
  isLongJump: state.isLongJump,
  cameraIndex: cameraIndex,
  cameraCount: state.expectedCameraCount,
);

/// 「助跑道」 / 「沙坑・踏板」.
String cameraRoleName(AppLocalizations l10n, LongJumpCameraRole role) => switch (role) {
  LongJumpCameraRole.runway => l10n.cameraRoleRunway,
  LongJumpCameraRole.pit => l10n.cameraRolePit,
};

/// What to frame with a camera of [role].
String cameraRoleHint(AppLocalizations l10n, LongJumpCameraRole role) => switch (role) {
  LongJumpCameraRole.runway => l10n.cameraRoleRunwayHint,
  LongJumpCameraRole.pit => l10n.cameraRolePitHint,
};

/// 「相機 2」, or 「相機 2（沙坑・踏板）」 when the camera has a long-jump [role].
String cameraPositionName(AppLocalizations l10n, int cameraIndex, {LongJumpCameraRole? role}) {
  final name = '${l10n.camera} ${cameraIndex + 1}';
  return role == null ? name : l10n.cameraWithRole(name, cameraRoleName(l10n, role));
}

/// "Camera 2", in red with a remark when another phone has the same position; long jump: with what
/// the camera films.
class CameraPositionLabel extends StatelessWidget {
  const CameraPositionLabel({
    super.key,
    required this.cameraIndex,
    required this.isDuplicated,
    this.role,
  });

  final int cameraIndex;
  final bool isDuplicated;
  final LongJumpCameraRole? role;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = cameraPositionName(l10n, cameraIndex, role: role);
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
