import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_state.dart';

/// Host and monitors: what each camera shows (updated every 4 s, every 10 s during a take, and right
/// after a camera was moved), so the framing can be checked without walking to every phone.
class CameraPreviewGrid extends ConsumerWidget {
  const CameraPreviewGrid({super.key});

  static const double _spacing = 8;
  static const double _maxTileWidth = 320;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cameraCount = ref.watch(recordControllerProvider.select((s) => s.expectedCameraCount));
    final previews = ref.watch(recordControllerProvider.select((s) => s.cameraPreviews));
    final shifts = ref.watch(recordControllerProvider.select((s) => s.cameraLevelShifts));
    final members = ref.watch(recordControllerProvider.select((s) => s.members));
    final names = {
      for (final member in members)
        if (member.cameraIndex != null && member.deviceName.isNotEmpty)
          member.cameraIndex!: member.deviceName,
    };
    final anchorShifts = {
      for (final member in members)
        if (member.cameraIndex != null && member.anchorShiftDegrees != null)
          member.cameraIndex!: member.anchorShiftDegrees!,
    };
    if (cameraCount <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('各相機畫面', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final fitted = (constraints.maxWidth - _spacing * (cameraCount - 1)) / cameraCount;
              final tileWidth = fitted.clamp(140.0, _maxTileWidth);
              return Wrap(
                spacing: _spacing,
                runSpacing: _spacing,
                children: [
                  for (var index = 0; index < cameraCount; index++)
                    SizedBox(
                      width: tileWidth,
                      child: _PreviewTile(
                        cameraIndex: index,
                        name: names[index],
                        frame: previews[index],
                        shift: shifts[index],
                        anchorShift: anchorShifts[index],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PreviewTile extends StatelessWidget {
  const _PreviewTile({
    required this.cameraIndex,
    required this.name,
    required this.frame,
    required this.shift,
    this.anchorShift,
  });

  final int cameraIndex;
  final String? name;
  final CameraPreviewFrame? frame;
  final double? shift; // moved during the take
  final double? anchorShift; // moved after its anchors were set, before a take

  @override
  Widget build(BuildContext context) {
    final frame = this.frame;
    final shift = this.shift;
    final roll = frame?.roll;
    final pitch = frame?.pitch;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ColoredBox(
              color: Colors.black,
              child: frame == null
                  ? const Center(
                      child: Text('還沒有畫面', style: TextStyle(color: Colors.white70)),
                    )
                  : Image.memory(frame.jpeg, fit: BoxFit.contain, gaplessPlayback: true),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name == null ? '相機 ${cameraIndex + 1}' : '相機 ${cameraIndex + 1} · $name',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (roll != null && pitch != null)
                  Text(
                    '左右 ${roll.abs().toStringAsFixed(1)}° · 前後 ${pitch.abs().toStringAsFixed(1)}°',
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                if (shift != null)
                  Text(
                    '被移動 ${shift.toStringAsFixed(1)}°，請確認取景和錨點',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                if (anchorShift != null)
                  Text(
                    '標好錨點後被移動 ${anchorShift!.toStringAsFixed(1)}°，請確認錨點',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.orange[900],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                if (frame != null)
                  Text(
                    '更新於 ${_clock(frame.receivedAt)}',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _clock(DateTime time) =>
      [time.hour, time.minute, time.second].map((v) => v.toString().padLeft(2, '0')).join(':');
}
