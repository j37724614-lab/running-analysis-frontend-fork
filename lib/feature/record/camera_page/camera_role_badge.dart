import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/anchor/pit_camera.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/room/camera_position_label.dart';
import 'package:frontend/utils/locale_provider.dart';

const _runwayColor = Color(0xFF42A5F5);
const _pitColor = Color(0xFFFFB300);

Color _roleColor(LongJumpCameraRole role) =>
    role == LongJumpCameraRole.pit ? _pitColor : _runwayColor;

IconData _roleIcon(LongJumpCameraRole role) =>
    role == LongJumpCameraRole.pit ? Icons.flag : Icons.directions_run;

/// 「相機 2：拍沙坑・踏板」 on the camera view of a long-jump room, so whoever holds the phone sees
/// what it is meant to film. Nothing outside a long jump or before a position is picked.
class CameraRoleBadge extends ConsumerWidget {
  const CameraRoleBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recordControllerProvider);
    final role = cameraRoleInRoom(state, state.myCameraIndex);
    if (role == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final color = _roleColor(role);
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_roleIcon(role), size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            l10n.cameraRoleBadge(
              '${l10n.camera} ${state.myCameraIndex! + 1}',
              cameraRoleName(l10n, role),
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansTC',
            ),
          ),
        ],
      ),
    );
  }
}

/// What to frame with this camera, shown while the anchors are marked and in the distance dialog.
class CameraRoleHint extends StatelessWidget {
  const CameraRoleHint({super.key, required this.role});

  final LongJumpCameraRole role;

  @override
  Widget build(BuildContext context) {
    final color = _roleColor(role);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_roleIcon(role), size: 15, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              cameraRoleHint(context.l10n, role),
              style: const TextStyle(color: Colors.white, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
