import 'package:flutter/material.dart';
import 'package:frontend/feature/record/record_card.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/room/camera_position_label.dart';
import 'package:frontend/feature/record/take_results/take_result.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Host and monitors: for the latest take, whether each camera really recorded, kept its video on
/// the phone and got it to the server; the takes before in one line each.
class TakeResultsCard extends StatelessWidget {
  const TakeResultsCard({super.key, required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context) {
    final takes = state.takeResults;
    if (takes.isEmpty) return const SizedBox.shrink();
    final latest = takes.first;
    return RecordCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const Text('各台影片', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(takeHeading(latest), style: TextStyle(color: Colors.grey[700])),
          for (final camera in latest.cameras)
            _CameraRow(state: state, take: latest, camera: camera),
          if (takes.length > 1) ...[
            const Divider(),
            Text(
              '前幾趟',
              style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.bold),
            ),
            for (final take in takes.skip(1))
              Text(
                '${takeHeading(take)}：${takeSummary(take)}',
                style: TextStyle(color: take.problemCount > 0 ? Colors.red[700] : Colors.grey[700]),
              ),
          ],
        ],
      ),
    );
  }
}

class _CameraRow extends StatelessWidget {
  const _CameraRow({required this.state, required this.take, required this.camera});

  final RecordState state;
  final TakeResult take;
  final CameraTakeResult camera;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (camera.state) {
      _ when camera.isDone(recordOnly: take.recordOnly) && !camera.sizeDiffers => (
        Icons.check_circle,
        Colors.green[700],
      ),
      CameraTakeState.recording => (Icons.fiber_manual_record, Colors.red),
      CameraTakeState.recorded || CameraTakeState.saved => (Icons.hourglass_top, Colors.blue[700]),
      CameraTakeState.uploadFailed ||
      CameraTakeState.uploaded => (Icons.warning_amber_rounded, Colors.orange[800]),
      CameraTakeState.unknown => (Icons.help_outline, Colors.grey),
      CameraTakeState.noVideo || CameraTakeState.missing => (Icons.cancel, Colors.red[700]),
    };
    final name = cameraPositionName(
      context.l10n,
      camera.cameraIndex,
      role: cameraRoleInRoom(state, camera.cameraIndex),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Icon(icon, color: color, size: 20),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$name　',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(text: cameraTakeText(camera, recordOnly: take.recordOnly)),
                if (camera.movedDuringTake)
                  TextSpan(
                    text: '\n錄影中被移動最多 ${camera.levelMaxDrift!.toStringAsFixed(1)}°，請看影片確認',
                    style: TextStyle(color: Colors.orange[900], fontWeight: FontWeight.bold),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "10:35 王小明（純錄影）"
String takeHeading(TakeResult take) {
  final at = take.startedAt;
  String two(int v) => v.toString().padLeft(2, '0');
  return [
    if (at != null) '${two(at.hour)}:${two(at.minute)}',
    if ((take.runnerName ?? '').isNotEmpty) take.runnerName!,
    if (take.recordOnly) '（純錄影）',
  ].join(' ');
}

/// "3/3 已上傳", "2/3 已存到相簿 · 1 台有問題"
String takeSummary(TakeResult take) {
  final done = '${take.doneCount}/${take.cameras.length} ${take.recordOnly ? '已存好' : '已上傳'}';
  return take.problemCount > 0 ? '$done · ${take.problemCount} 台有問題' : done;
}

/// What one camera's video of a take is at, in words.
String cameraTakeText(CameraTakeResult camera, {required bool recordOnly}) {
  final size = camera.sizeBytes == null ? '' : ' · ${formatVideoSize(camera.sizeBytes!)}';
  return switch (camera.state) {
    CameraTakeState.recording => '錄影中',
    CameraTakeState.recorded => '已錄好，正在存進手機',
    CameraTakeState.saved => switch (camera.savedTo) {
      'photos' => '已存到這台的相簿$size',
      'download' => '已下載到這台電腦$size',
      _ => recordOnly ? '已存在手機$size' : '已存在手機$size，等待上傳',
    },
    CameraTakeState.uploaded when camera.sizeDiffers =>
      '伺服器收到的檔案 ${formatVideoSize(camera.serverSizeBytes!)}，'
          '和手機上的 ${formatVideoSize(camera.sizeBytes!)} 不同，請檢查影片',
    CameraTakeState.uploaded =>
      '伺服器已收到'
          '${camera.serverSizeBytes == null ? size : ' · ${formatVideoSize(camera.serverSizeBytes!)}'}',
    CameraTakeState.uploadFailed => '上傳失敗，影片還在那台手機上，可以在那台重試上傳',
    CameraTakeState.noVideo => '沒有影片：${noVideoReasonText(camera.reason)}',
    CameraTakeState.missing => '這一趟沒有這台的影片（沒有手機在這個位置，或中途斷線）',
    CameraTakeState.unknown => '狀態不明，請更新 App',
  };
}

String noVideoReasonText(String? reason) => switch (reason) {
  'startFailed' => '開始錄影失敗',
  'notRecording' => '停止時相機沒在錄影',
  'stopFailed' => '停止錄影失敗',
  'notSaved' => '影片沒能存進手機',
  'missedTake' => '那台沒收到開始錄影（網路斷了）',
  _ => '原因不明',
};

/// "182 MB", "8.4 MB" (as the phones count: 1 MB = 1,000,000 bytes).
String formatVideoSize(int bytes) {
  final mb = bytes / 1000000;
  if (mb >= 1000) return '${(mb / 1000).toStringAsFixed(1)} GB';
  return mb >= 10 ? '${mb.round()} MB' : '${mb.toStringAsFixed(1)} MB';
}
