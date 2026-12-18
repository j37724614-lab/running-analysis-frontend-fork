import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/guide/guide_steps_factory.dart';
import 'package:frontend/feature/record/record_card.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/room/camera_position_label.dart';
import 'package:frontend/feature/record/room_readiness.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The host's expandable tile for recording on this phone.
class HostCameraCard extends ConsumerStatefulWidget {
  const HostCameraCard({super.key, required this.state});

  final RecordState state;

  @override
  ConsumerState<HostCameraCard> createState() => _HostCameraCardState();
}

class _HostCameraCardState extends ConsumerState<HostCameraCard> {
  final ExpansibleController _expansionController = ExpansibleController();

  @override
  void dispose() {
    _expansionController.dispose();
    super.dispose();
  }

  void _setRecording(bool enabled) {
    final controller = ref.read(recordControllerProvider.notifier);
    if (enabled) {
      controller.toggleMasterRecording(true, 0);
    } else {
      controller.toggleMasterRecording(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final l10n = context.l10n;

    // 監聽狀態變化來觸發動畫，而不使用會破壞動畫的 Key
    ref.listen(recordControllerProvider.select((current) => current.isRecordingEnabled), (
      previous,
      next,
    ) {
      if (next) {
        _expansionController.expand();
      } else {
        _expansionController.collapse();
      }
    });

    return RecordCard(
      key: GuideKeys.recordLocalRecordKey,
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          controller: _expansionController,
          maintainState: true,
          initiallyExpanded: state.isRecordingEnabled,
          onExpansionChanged: (expanded) {
            if (expanded != state.isRecordingEnabled) _setRecording(expanded);
          },
          title: Text(l10n.localRecording, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: state.isRecordingEnabled
              ? CameraPositionLabel(
                  cameraIndex: state.myCameraIndex!,
                  isDuplicated: RoomReadiness(state).isDuplicated(state.myCameraIndex),
                  role: cameraRoleInRoom(state, state.myCameraIndex),
                )
              : Text(l10n.roleMaster),
          trailing: Switch(value: state.isRecordingEnabled, onChanged: _setRecording),
          children: [_HostCameraPositionPicker(state: state)],
        ),
      ),
    );
  }
}

class _HostCameraPositionPicker extends ConsumerWidget {
  const _HostCameraPositionPicker({required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(),
          const SizedBox(height: 8),
          Text(
            l10n.selectCameraPosition,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: List.generate(
                state.expectedCameraCount,
                (index) => ChoiceChip(
                  label: Text(
                    cameraPositionName(l10n, index, role: cameraRoleInRoom(state, index)),
                  ),
                  selected: state.myCameraIndex == index,
                  onSelected: (selected) {
                    if (selected) {
                      ref
                          .read(recordControllerProvider.notifier)
                          .toggleMasterRecording(true, index);
                    }
                  },
                ),
              ),
            ),
          ),
          if (RoomReadiness(state).isDuplicated(state.myCameraIndex)) ...[
            const SizedBox(height: 8),
            const DuplicatePositionWarning(),
          ],
        ],
      ),
    );
  }
}
