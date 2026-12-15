import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/level/camera_level_helper.dart';
import 'package:frontend/feature/record/level/camera_level_provider.dart';
import 'package:frontend/feature/record/photos_backup/keep_takes_in_photos.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:toastification/toastification.dart';

const _onColor = Color(0xFF00E676);

/// Green when every take also goes to Photos. A tap flips it and says what it now does, since the
/// icon alone does not.
class KeepInPhotosButton extends ConsumerWidget {
  const KeepInPhotosButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keep = ref.watch(keepTakesInPhotosProvider);
    return Tooltip(
      message: '每一趟都存一份到相簿',
      child: GestureDetector(
        onTap: () {
          final next = !keep;
          unawaited(ref.read(keepTakesInPhotosProvider.notifier).set(next));
          toastification.show(
            context: context,
            title: Text(
              next ? '每一趟都存一份到相簿：開' : '每一趟都存一份到相簿：關',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            description: Text(
              next ? '之後錄的每一趟都會另存到「照片」，上傳分析照常進行。每趟約數十 MB，請留意手機空間。' : '只有沒錄完整的那一趟會另存到相簿。',
            ),
            type: ToastificationType.info,
            style: ToastificationStyle.minimal,
            alignment: Alignment.bottomCenter,
            autoCloseDuration: const Duration(seconds: 4),
          );
        },
        child: _RoundButton(
          icon: keep ? Icons.photo_library : Icons.photo_library_outlined,
          iconSize: 20,
          isOn: keep,
        ),
      ),
    );
  }
}

/// Shows or hides the level on the picture.
class CameraLevelButton extends ConsumerWidget {
  const CameraLevelButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isShown = ref.watch(showCameraLevelProvider);
    return Tooltip(
      message: context.l10n.levelIndicator,
      child: GestureDetector(
        onTap: () {
          ref.read(showCameraLevelProvider.notifier).state = !isShown;
          CameraLevelHelper.instance.requestPermission();
        },
        child: _RoundButton(
          icon: Icons.screen_rotation_alt,
          isOn: isShown,
          onIconColor: Colors.black87,
        ),
      ),
    );
  }
}

class FullscreenButton extends StatelessWidget {
  const FullscreenButton({super.key, required this.isFullscreen, required this.onTap});

  final bool isFullscreen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: _RoundButton(icon: isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen),
  );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    this.iconSize = 24,
    this.isOn = false,
    this.onIconColor = Colors.white,
  });

  final IconData icon;
  final double iconSize;
  final bool isOn;
  final Color onIconColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: isOn ? _onColor.withValues(alpha: 0.9) : Colors.black54,
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: isOn ? onIconColor : Colors.white, size: iconSize),
  );
}
