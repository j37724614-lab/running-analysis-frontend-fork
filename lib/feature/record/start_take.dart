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
  } else if (room.anchorMovedCameras.isNotEmpty || room.pitCameraWithoutTakeoffLine != null) {
    unawaited(_startAfterAsking(context, controller, room, names));
  } else {
    controller.startRecording();
  }
}

/// Asks about each thing that would spoil the take's measurements, one after the other; starts
/// when the host lets every one go.
Future<void> _startAfterAsking(
  BuildContext context,
  RecordController controller,
  RoomReadiness room,
  String Function(List<int>) names,
) async {
  if (room.anchorMovedCameras.isNotEmpty &&
      !await _startDespiteMovedCameras(context, room.anchorMovedCameras, names)) {
    return;
  }
  final pit = room.pitCameraWithoutTakeoffLine;
  if (pit != null && (!context.mounted || !await _startWithoutTakeoffLine(context, names([pit])))) {
    return;
  }
  controller.startRecording();
}

/// Cameras moved since their anchors were set: a take now is measured with anchors that may not
/// fit. The host decides.
Future<bool> _startDespiteMovedCameras(
  BuildContext context,
  Map<int, double> moved,
  String Function(List<int>) names,
) => _askToStartAnyway(
  context,
  title: '有相機標好錨點後被移動過',
  content: [
    for (final entry in moved.entries) '${names([entry.key])}：${entry.value.toStringAsFixed(1)}°',
    '',
    '錨點可能對不上畫面，量出來的距離和速度會不準。建議先到那台重新標錨點，或確認後按「錨點沒問題」。',
  ].join('\n'),
  backLabel: '先去確認',
);

/// The pit camera has no locked take-off line: the board is then looked for by colour alone, which
/// fails in dusk shade or against the light, and then no foul can be judged. The host decides.
Future<bool> _startWithoutTakeoffLine(BuildContext context, String pitCamera) => _askToStartAnyway(
  context,
  title: '沙坑機還沒鎖定起跳線',
  content:
      '$pitCamera 沒有鎖定起跳線，分析時只能靠顏色自動找踏板。傍晚、陰影或逆光時常常找不到，'
      '就判定不了有沒有踩線。建議先到沙坑機點一下踏板（或「手動選板」）鎖定。',
  backLabel: '先去鎖定',
);

/// Something would spoil the take's measurements: true when the host starts anyway.
Future<bool> _askToStartAnyway(
  BuildContext context, {
  required String title,
  required String content,
  required String backLabel,
}) async {
  final start = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(content),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(backLabel)),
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
  return start == true;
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
