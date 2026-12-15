import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/countdown_sound.dart';
import 'package:frontend/feature/record/record_controller.dart';

/// Until the room's common start time comes (about 2 s after the host presses start), shows how
/// many seconds are left, so nobody takes off before the cameras are filming; beeps each second and
/// plays a start tone with a vibration when filming starts (see CountdownCues).
class StartCountdownOverlay extends ConsumerStatefulWidget {
  const StartCountdownOverlay({super.key});

  @override
  ConsumerState<StartCountdownOverlay> createState() => _StartCountdownOverlayState();
}

class _StartCountdownOverlayState extends ConsumerState<StartCountdownOverlay> {
  Timer? _ticker;
  final CountdownCues _cues = CountdownCues();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) => _onTick());
    WidgetsBinding.instance.addPostFrameCallback((_) => _onTick());
  }

  void _onTick() {
    if (!mounted) return;
    final remaining = _remaining();
    if (remaining != null) unawaited(CountdownSound.play(_cues.next(remaining)));
    if (remaining == null || remaining <= Duration.zero) _ticker?.cancel();
    setState(() {});
  }

  Duration? _remaining() {
    final recordController = ref.read(recordControllerProvider.notifier);
    return recordController.scheduledStartTime?.difference(recordController.serverNow());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _remaining();
    if (remaining == null || remaining <= Duration.zero) {
      return const SizedBox.shrink();
    }
    final seconds = (remaining.inMilliseconds / 1000).ceil();
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '$seconds 秒後開始錄影',
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
