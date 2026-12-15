import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/camera_page/record_camera.dart';
import 'package:frontend/feature/record/lens/lens_zoom.dart';
import 'package:frontend/feature/record/record_controller.dart';

class CameraZoomSlider extends ConsumerWidget {
  const CameraZoomSlider({super.key, required this.camera});

  final RecordCamera camera;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    children: [
      Expanded(
        child: Center(
          child: RotatedBox(
            quarterTurns: 3,
            child: SizedBox(
              width: 200,
              child: Slider(
                value: camera.zoom,
                min: camera.minZoom,
                max: camera.maxZoom,
                activeColor: Colors.white,
                inactiveColor: Colors.white30,
                onChangeStart: (_) =>
                    ref.read(recordControllerProvider.notifier).invalidateCameraCalibration(),
                onChanged: camera.previewZoom,
                onChangeEnd: camera.setZoom,
              ),
            ),
          ),
        ),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
        child: Text(
          '${camera.zoom.toStringAsFixed(1)}x',
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
    ],
  );
}

/// As in the built-in Camera: 0.5x the ultra-wide lens, 1.0x the main lens, 2.0x the main lens
/// zoomed in.
class CameraZoomPresets extends StatelessWidget {
  const CameraZoomPresets({super.key, required this.camera});

  final RecordCamera camera;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(18)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final preset in LensZoom.presets(
          hasUltraWide: camera.hasUltraWide,
          maxZoom: camera.maxZoom,
        ))
          _buildPreset(preset),
      ],
    ),
  );

  Widget _buildPreset(double zoom) {
    final isSelected = LensZoom.isPreset(camera.zoom, zoom);
    return GestureDetector(
      onTap: isSelected ? null : () => camera.setZoom(zoom),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          '${zoom.toStringAsFixed(1)}x',
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
