import 'package:flutter/material.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';

/// Keyboard shortcuts of the review videos, modelled on YouTube's
/// (https://support.google.com/youtube/answer/7631406) with the times scaled to 2-3 s jump clips:
/// YouTube's 5 s / 10 s seeks would jump straight to the end, so the arrows step one frame and J / L
/// seek 0.5 s; ↑ / ↓ (volume on YouTube -- these videos have no sound) change the speed.
/// Groups of (key alternatives, action). Each alternative is a list of keys pressed together.
/// The keys listed in the help panel (one per action). K, , / ., Shift + < / > (YouTube's own keys) keep
/// working too but are not listed, to keep the panel short.
List<(String group, List<(List<String> keys, String action)> rows)> _videoShortcutGroups(
  BuildContext context,
) => [
  (
    context.l10n.reviewShortcutPlaySection,
    [
      ([context.l10n.reviewSpaceKey], context.l10n.reviewPlayPauseReplay),
    ],
  ),
  (
    context.l10n.reviewFrameSeekSection,
    [
      (['←', '→'], context.l10n.reviewPreviousNextFrame),
      (['J', 'L'], context.l10n.reviewSeekHalfSecond),
      (['0', '–', '9'], context.l10n.reviewSeekPercent),
      (['Home', 'End'], context.l10n.reviewSeekBounds),
    ],
  ),
  (
    context.l10n.reviewSpeedSection,
    [
      (['↑', '↓'], context.l10n.reviewAdjustSpeed),
    ],
  ),
  (
    context.l10n.reviewOtherShortcuts,
    [
      (['?'], context.l10n.reviewShowShortcuts),
    ],
  ),
];

const _ink = Color(0xFF111827);
const _ink2 = Color(0xFF374151);
const _muted = Color(0xFF6B7280);

/// A key drawn as a keycap; '+' and '–' between keys are plain joiners.
Widget _keycap(String label) {
  if (label == '+' || label == '–') {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Text(
        label,
        style: const TextStyle(fontSize: 13, color: _muted, fontWeight: FontWeight.w600),
      ),
    );
  }
  return Container(
    constraints: const BoxConstraints(minWidth: 28),
    margin: const EdgeInsets.symmetric(horizontal: 2),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0xFFF9FAFB),
      borderRadius: BorderRadius.circular(6),
      border: const Border(
        top: BorderSide(color: Color(0xFFD1D5DB)),
        left: BorderSide(color: Color(0xFFD1D5DB)),
        right: BorderSide(color: Color(0xFFD1D5DB)),
        bottom: BorderSide(color: Color(0xFF9CA3AF), width: 2),
      ),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink),
    ),
  );
}

Widget _keys(List<String> keys) => Wrap(
  crossAxisAlignment: WrapCrossAlignment.center,
  runSpacing: 4,
  children: keys.map(_keycap).toList(),
);

Future<void> showVideoShortcutsHelp(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.keyboard, size: 24, color: _ink),
                  const SizedBox(width: 10),
                  Text(
                    context.l10n.reviewVideoShortcuts,
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: _ink),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: context.l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: _ink2),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              for (final (group, rows) in _videoShortcutGroups(context)) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Text(
                    group,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1D4ED8),
                    ),
                  ),
                ),
                for (final (keys, action) in rows)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6))),
                    ),
                    child: Row(
                      children: [
                        SizedBox(width: 150, child: _keys(keys)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            action,
                            style: const TextStyle(
                              fontSize: 14,
                              color: _ink,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, size: 18, color: Color(0xFF1D4ED8)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.l10n.reviewFocusShortcutTip,
                        style: const TextStyle(fontSize: 13, color: _ink2, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _speedText(BuildContext context, double speed) => speed == 1.0
    ? context.l10n.reviewNormalSpeed
    : '${speed.toString().replaceAll(RegExp(r'\.0$'), '')}x';

/// Gives [child] (the review page body) the keyboard: any click inside takes the focus, then the keys of
/// [kVideoShortcuts] drive the active camera.
class VideoShortcuts extends ConsumerStatefulWidget {
  final String runSessionId;
  final Widget child;

  const VideoShortcuts({super.key, required this.runSessionId, required this.child});

  @override
  ConsumerState<VideoShortcuts> createState() => _VideoShortcutsState();
}

class _VideoShortcutsState extends ConsumerState<VideoShortcuts> {
  final FocusNode _focus = FocusNode(debugLabel: 'trial-video-shortcuts');

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    // leave browser / OS shortcuts (Ctrl+R, ⌘+L, …) alone
    if (keyboard.isControlPressed || keyboard.isMetaPressed || keyboard.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final character = event.character;
    if (character == '?') {
      showVideoShortcutsHelp(context);
      return KeyEventResult.handled;
    }
    final controller = ref.read(trialVideoControllerProvider(widget.runSessionId)).value;
    if (controller == null || controller.isDisposed) return KeyEventResult.ignored;
    final camera = controller.activeIndex;
    final repeat = event is KeyRepeatEvent;

    void speed(int direction) {
      controller.stepSpeed(direction);
      controller.showHint(_speedText(context, controller.speed));
    }

    void frame(int direction) {
      controller.stepFrame(camera, direction);
      controller.showHint(
        direction > 0 ? context.l10n.reviewNextFrameHint : context.l10n.reviewPreviousFrameHint,
      );
    }

    void seek(int milliseconds) {
      controller.seekBy(camera, Duration(milliseconds: milliseconds));
      controller.showHint(
        milliseconds > 0 ? context.l10n.reviewSeekForwardHint : context.l10n.reviewSeekBackwardHint,
      );
    }

    // Speed first: Shift+. types '>' (and Shift+, '<').
    if (character == '>' || key == LogicalKeyboardKey.arrowUp) {
      speed(1);
    } else if (character == '<' || key == LogicalKeyboardKey.arrowDown) {
      speed(-1);
    } else if (key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.keyK ||
        character == 'k') {
      if (repeat) return KeyEventResult.handled; // holding the key must not flicker play/pause
      final willPlay = !controller.managers[camera].controller.value.isPlaying;
      controller.toggleSingle(camera);
      controller.showHint(willPlay ? context.l10n.reviewPlayHint : context.l10n.reviewPauseHint);
    } else if (key == LogicalKeyboardKey.arrowRight || character == '.' || character == '。') {
      frame(1);
    } else if (key == LogicalKeyboardKey.arrowLeft || character == ',' || character == '，') {
      frame(-1);
    } else if (key == LogicalKeyboardKey.keyL || character == 'l') {
      seek(500);
    } else if (key == LogicalKeyboardKey.keyJ || character == 'j') {
      seek(-500);
    } else if (key == LogicalKeyboardKey.home) {
      controller.seekToFraction(camera, 0);
      controller.showHint(context.l10n.reviewStartHint);
    } else if (key == LogicalKeyboardKey.end) {
      controller.seekToFraction(camera, 1);
      controller.showHint(context.l10n.reviewEndHint);
    } else if (character != null && character.length == 1 && '0123456789'.contains(character)) {
      final tenth = int.parse(character);
      controller.seekToFraction(camera, tenth / 10);
      controller.showHint('${tenth * 10}%');
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _focus.requestFocus(),
      child: Focus(focusNode: _focus, autofocus: true, onKeyEvent: _onKey, child: widget.child),
    );
  }
}
