import 'dart:async';

import 'package:flutter/material.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/room/camera_position_label.dart';
import 'package:frontend/feature/record/room_readiness.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:toastification/toastification.dart';

/// The host pressed start: starts the take, or tells the host what the room still misses. The two
/// screens with a start button word two of the notices their own way.
void startTakeIfReady(
  BuildContext context, {
  required RecordState state,
  required RecordController controller,
  required String noRunnerNotice,
  required String Function(int connected, int total) notConnectedNotice,
}) {
  final l10n = context.l10n;
  final room = RoomReadiness(state);
  String names(List<int> indexes) =>
      indexes.map((i) => cameraPositionName(l10n, i, role: cameraRoleInRoom(state, i))).join('、');

  // 純錄影 analyses nothing: no runner is needed (the name only helps tell the videos apart)
  if (state.runnerId == null && !state.recordOnly) {
    _showNotice(context, noRunnerNotice);
  } else if (room.duplicatedIndexes.isNotEmpty) {
    _showNotice(context, l10n.duplicateCameraPositionError(names(room.duplicatedIndexes)));
  } else if (!room.areAllConnected) {
    _showNotice(context, notConnectedNotice(room.connectedCount, state.expectedCameraCount));
  } else if (!room.areAllReady) {
    final missing = [
      if (room.isHostNotReady) ...[
        if (!state.isPhysicallyReady) l10n.orientationLandscapeRequired,
        if (!state.anchorIsSet && !state.recordOnly) l10n.pleaseSetAnchorFullscreen,
      ],
      if (room.notReadyIndexes.isNotEmpty) l10n.slavesNotReadyWarning(names(room.notReadyIndexes)),
    ];
    // nothing found: the server has not heard yet that this phone became ready
    if (missing.isEmpty) {
      missing.add(
        state.recordOnly ? l10n.orientationLandscapeRequired : l10n.pleaseSetAnchorFullscreen,
      );
    }
    controller.notifyNotReady();
    _showNotice(context, missing.join('\n'), isWarning: true);
  } else if (room.anchorMovedCameras.isNotEmpty) {
    unawaited(_startDespiteMovedCameras(context, controller, room.anchorMovedCameras, names));
  } else {
    controller.startRecording();
  }
}

/// Cameras moved since their anchors were set: a take now is measured with anchors that may not
/// fit. The host decides.
Future<void> _startDespiteMovedCameras(
  BuildContext context,
  RecordController controller,
  Map<int, double> moved,
  String Function(List<int>) names,
) async {
  final start = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('有相機標好錨點後被移動過'),
      content: Text(
        [
          for (final entry in moved.entries)
            '${names([entry.key])}：${entry.value.toStringAsFixed(1)}°',
          '',
          '錨點可能對不上畫面，量出來的距離和速度會不準。建議先到那台重新標錨點，或確認後按「錨點沒問題」。',
        ].join('\n'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('先去確認')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('仍要開始'),
        ),
      ],
    ),
  );
  if (start == true) controller.startRecording();
}

void _showNotice(BuildContext context, String message, {bool isWarning = false}) {
  toastification.show(
    context: context,
    title: Text(
      isWarning ? 'Warning' : 'Error',
      style: const TextStyle(fontWeight: FontWeight.bold),
    ),
    description: Text(message),
    type: isWarning ? ToastificationType.warning : ToastificationType.error,
    style: ToastificationStyle.minimal,
    alignment: Alignment.bottomCenter,
    autoCloseDuration: const Duration(seconds: 4),
  );
}
