import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/guide/guide_steps_factory.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/room/camera_position_label.dart';
import 'package:frontend/feature/record/room_readiness.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Lets a non-host phone change its camera position between takes.
class CameraPositionPicker extends ConsumerWidget {
  const CameraPositionPicker({super.key, required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final count = state.expectedCameraCount > 0 ? state.expectedCameraCount : maxCameraCount;
    final isDuplicated = RoomReadiness(state).isDuplicated(state.myCameraIndex);

    return Column(
      key: GuideKeys.recordSlaveCameraPosKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.changeCameraPosition, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          value: state.myCameraIndex != null && state.myCameraIndex! < count
              ? state.myCameraIndex
              : null,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.camera_alt),
          ),
          items: List.generate(
            count,
            (index) => DropdownMenuItem(
              value: index,
              child: Text(cameraPositionName(l10n, index, role: cameraRoleInRoom(state, index))),
            ),
          ),
          onChanged: (value) {
            if (value != null) {
              ref.read(recordControllerProvider.notifier).joinRoom(state.roomId!, value);
            }
          },
        ),
        if (isDuplicated) ...[const SizedBox(height: 8), const DuplicatePositionWarning()],
      ],
    );
  }
}
