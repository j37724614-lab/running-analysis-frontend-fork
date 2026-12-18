import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/analysis/analysis_run_controller.dart';
import 'package:frontend/feature/guide/guide_steps_factory.dart';
import 'package:frontend/feature/record/record_card.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/room/runner_picker.dart';
import 'package:frontend/feature/record/room/slow_network_controls.dart';
import 'package:frontend/feature/upload/widget/running_direction_selector.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The host's runner, analysis, direction, FPS, and note settings.
class TakeSettingsCard extends ConsumerWidget {
  const TakeSettingsCard({super.key, required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(recordControllerProvider.notifier);
    final localEnabled = ref.watch(localAnalysisFeatureEnabledProvider);
    final longJumpAllowed = state.analysisMode.canAnalyze(isLongJump: true);

    return RecordCard(
      key: GuideKeys.recordConfigKey,
      child: Column(
        spacing: 16,
        children: [
          Text(
            context.l10n.cameraSettings,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              context.l10n.recordOnlyMode,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            subtitle: Text(context.l10n.recordOnlyModeDescription),
            value: state.recordOnly,
            onChanged: controller.setRecordOnly,
          ),
          if (localEnabled && !state.recordOnly)
            _AnalysisModePicker(state: state, longJumpAllowed: longJumpAllowed),
          RunnerPicker(state: state),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              context.l10n.longJumpMode,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            subtitle: Text(context.l10n.longJumpModeDescription),
            value: state.isLongJump,
            // always possible to switch off, whatever the last host left here
            onChanged: longJumpAllowed || state.isLongJump ? controller.setLongJump : null,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: RunningDirectionSelector(
              value: state.runningDirection,
              onChanged: controller.setRunningDirection,
            ),
          ),
          _FpsPicker(fps: state.fps),
          const _NoteField(),
          if (state.analysisMode == AnalysisMode.server && !state.recordOnly)
            SlowNetworkControls(state: state),
        ],
      ),
    );
  }
}

class _AnalysisModePicker extends ConsumerWidget {
  const _AnalysisModePicker({required this.state, required this.longJumpAllowed});

  final RecordState state;
  final bool longJumpAllowed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysisState = ref.watch(analysisRunControllerProvider);
    return Column(
      spacing: 16,
      children: [
        SegmentedButton<AnalysisMode>(
          segments: [
            const ButtonSegment(value: AnalysisMode.server, label: Text('Server')),
            ButtonSegment(
              value: AnalysisMode.local,
              label: const Text('Local'),
              enabled:
                  state.expectedCameraCount == 1 &&
                  AnalysisMode.local.canAnalyze(isLongJump: state.isLongJump),
            ),
          ],
          selected: {state.analysisMode},
          onSelectionChanged: analysisState.isRunning
              ? null
              : (selection) =>
                    ref.read(recordControllerProvider.notifier).setAnalysisMode(selection.single),
        ),
        Text(
          state.expectedCameraCount == 1
              ? context.l10n.localRecordingAnalysisDescription
              : context.l10n.localRecordingSingleCameraOnly,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: state.expectedCameraCount == 1 ? Colors.black54 : Colors.orange[800],
          ),
        ),
        if (state.isLongJump || !longJumpAllowed)
          Text(context.l10n.longJumpServerOnly, textAlign: TextAlign.center),
      ],
    );
  }
}

class _FpsPicker extends ConsumerWidget {
  const _FpsPicker({required this.fps});

  final int fps;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Row(
      spacing: 16,
      children: [
        _SettingLabel(l10n.fps),
        DropdownButtonHideUnderline(
          child: DropdownButton2<int>(
            hint: Text(l10n.fps, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            value: fps,
            items: [30, 60]
                .map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: Text(
                      value.toString(),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                ref.read(recordControllerProvider.notifier).setFps(value);
              }
            },
            buttonStyleData: ButtonStyleData(
              width: 100,
              padding: const EdgeInsets.symmetric(vertical: 4),
              overlayColor: WidgetStateProperty.all(Colors.transparent),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Theme.of(context).primaryColor)),
              ),
            ),
            iconStyleData: const IconStyleData(
              icon: Icon(Icons.arrow_forward_ios_outlined),
              iconSize: 12,
            ),
            dropdownStyleData: DropdownStyleData(
              maxHeight: 200,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
            ),
            menuItemStyleData: const MenuItemStyleData(
              height: 40,
              padding: EdgeInsets.only(left: 12, right: 12),
            ),
          ),
        ),
      ],
    );
  }
}

class _NoteField extends ConsumerWidget {
  const _NoteField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Row(
      spacing: 16,
      children: [
        _SettingLabel(l10n.notes),
        Expanded(
          child: TextField(
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              isDense: true,
              hintText: l10n.notes,
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Theme.of(context).primaryColor),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Theme.of(context).primaryColor),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onChanged: ref.read(recordControllerProvider.notifier).setNote,
          ),
        ),
      ],
    );
  }
}

class _SettingLabel extends StatelessWidget {
  const _SettingLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }
}
