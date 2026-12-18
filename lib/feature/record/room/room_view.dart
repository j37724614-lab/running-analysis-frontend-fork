import 'package:flutter/material.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/guide/guide_steps_factory.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/room/camera_position_picker.dart';
import 'package:frontend/feature/record/room/control_request_button.dart';
import 'package:frontend/feature/record/room/device_list.dart';
import 'package:frontend/feature/record/room/host_camera_card.dart';
import 'package:frontend/feature/record/room/room_header.dart';
import 'package:frontend/feature/record/room/slow_network_controls.dart';
import 'package:frontend/feature/record/room/take_controls.dart';
import 'package:frontend/feature/record/room/take_settings_card.dart';
import 'package:frontend/feature/record/room/upload_queue_card.dart';
import 'package:frontend/feature/record/take_results/take_results_card.dart';
import 'package:frontend/feature/record/widget/camera_preview_grid.dart';
import 'package:frontend/feature/record/widget/record_camera_view.dart';
import 'package:frontend/feature/record/widget/record_tour_placeholder_view.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Lists the visible parts of a joined recording room in display order.
class RoomView extends StatelessWidget {
  const RoomView({super.key, required this.state, required this.isTourDemo, required this.onLeave});

  final RecordState state;
  final bool isTourDemo;
  final VoidCallback onLeave;

  bool get _canChangeRoomSetup =>
      state.status != RecordStatus.recording && state.status != RecordStatus.uploading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 24,
          children: [
            RoomHeader(state: state),
            if (state.role == RecordRole.master && _canChangeRoomSetup) ...[
              TakeSettingsCard(state: state),
              HostCameraCard(state: state),
            ],
            if (state.role == RecordRole.slave && _canChangeRoomSetup)
              CameraPositionPicker(state: state),
            if (state.slowNetworkMode && state.analysisMode == AnalysisMode.server)
              const SlowNetworkBadge(),
            if (state.role.watchesCameras) const CameraPreviewGrid(),
            if (state.role.watchesCameras) TakeResultsCard(state: state),
            DeviceList(state: state),
            if (state.role == RecordRole.master) TakeControls(state: state),
            if (state.role == RecordRole.slave || state.isRecordingEnabled || isTourDemo)
              KeyedSubtree(
                key: GuideKeys.recordCameraKey,
                child: isTourDemo
                    ? const RecordTourCameraPlaceholderView()
                    : const RecordCameraView(),
              ),
            if (state.uploadQueue.isNotEmpty) UploadQueueCard(state: state),
            if (state.role == RecordRole.slave || state.role == RecordRole.monitor) ...[
              const SizedBox(height: 16),
              ControlRequestButton(state: state),
            ],
            TextButton.icon(
              key: GuideKeys.recordLeaveRoomKey,
              icon: const Icon(Icons.exit_to_app),
              onPressed: onLeave,
              label: Text(context.l10n.leaveRoom),
            ),
          ],
        ),
      ),
    );
  }
}
