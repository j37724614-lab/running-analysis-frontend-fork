import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/entities/runner_info.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/upload/upload_controller.dart';
import 'package:frontend/feature/upload/widget/upload_enums.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:frontend/widget/async_value_widget.dart';
import 'package:shimmer/shimmer.dart';

/// Chooses an existing runner or adds a named runner for the next take.
class RunnerPicker extends ConsumerStatefulWidget {
  const RunnerPicker({super.key, required this.state});

  final RecordState state;

  @override
  ConsumerState<RunnerPicker> createState() => _RunnerPickerState();
}

class _RunnerPickerState extends ConsumerState<RunnerPicker> {
  String _newRunnerName = '';

  Future<void> _saveRunner() async {
    if (_newRunnerName.isEmpty) return;
    final controller = ref.read(recordControllerProvider.notifier);
    await controller.addRunner(_newRunnerName);
    if (!mounted) return;
    setState(() {
      _newRunnerName = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    // also while adding a runner, so that the list is there when the host goes back to choosing
    final runners = ref.watch(uploadRunnerListProvider);
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _RunnerSourceSwitch(source: state.runnerSource),
        if (state.runnerSource == RunnerSource.select)
          _ExistingRunnerChoice(state: state, runners: runners)
        else
          _NewRunnerField(
            onChanged: (value) => setState(() {
              _newRunnerName = value;
            }),
            onSave: _saveRunner,
          ),
      ],
    );
  }
}

class _RunnerSourceSwitch extends ConsumerWidget {
  const _RunnerSourceSwitch({required this.source});

  final RunnerSource source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return CustomSlidingSegmentedControl<RunnerSource>(
      initialValue: source,
      customSegmentSettings: CustomSegmentSettings(
        borderRadius: const BorderRadius.all(Radius.circular(25)),
      ),
      decoration: BoxDecoration(
        color: CupertinoColors.tertiarySystemFill,
        borderRadius: BorderRadius.circular(25),
      ),
      thumbDecoration: BoxDecoration(
        color: Theme.of(context).primaryColor,
        borderRadius: BorderRadius.circular(25),
      ),
      onValueChanged: (RunnerSource? value) {
        if (value != null) {
          ref.read(recordControllerProvider.notifier).setRunnerSource(value);
        }
      },
      children: {
        RunnerSource.select: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            l10n.selectRunner,
            style: TextStyle(
              fontSize: 16,
              fontWeight: source == RunnerSource.select ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        RunnerSource.add: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            l10n.addRunner,
            style: TextStyle(
              fontSize: 16,
              fontWeight: source == RunnerSource.add ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      },
    );
  }
}

class _ExistingRunnerChoice extends StatelessWidget {
  const _ExistingRunnerChoice({required this.state, required this.runners});

  final RecordState state;
  final AsyncValue<List<RunnerInfo>> runners;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 200),
      child: AsyncValueWidget(
        value: runners,
        loading: const _RunnerLoadingLabel(),
        data: (items) => _RunnerDropdown(state: state, items: items),
      ),
    );
  }
}

class _NewRunnerField extends StatelessWidget {
  const _NewRunnerField({required this.onChanged, required this.onSave});

  final ValueChanged<String> onChanged;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 200),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: TextField(
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                isDense: true,
                hintText: l10n.enterRunnerName,
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Theme.of(context).primaryColor),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Theme.of(context).primaryColor),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onChanged: onChanged,
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.black,
              backgroundColor: Theme.of(context).primaryColor,
            ),
            onPressed: onSave,
            label: Text(
              l10n.save,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            icon: const Icon(Icons.add_circle_rounded, color: Colors.white, size: 24),
          ),
        ],
      ),
    );
  }
}

class _RunnerLoadingLabel extends StatelessWidget {
  const _RunnerLoadingLabel();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Theme.of(context).primaryColorDark,
      highlightColor: Theme.of(context).primaryColor.withValues(alpha: 0.3),
      child: Container(
        height: 40,
        decoration: const BoxDecoration(border: Border(bottom: BorderSide())),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                context.l10n.selectRunner,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.arrow_forward_ios_outlined, size: 12),
          ],
        ),
      ),
    );
  }
}

class _RunnerDropdown extends ConsumerWidget {
  const _RunnerDropdown({required this.state, required this.items});

  final RecordState state;
  final List<RunnerInfo> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(recordControllerProvider.notifier);
    final isRunnerValid =
        state.runnerId != null && items.any((runner) => runner.id == state.runnerId);
    if (!isRunnerValid && state.runnerId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        controller.setRunner(null);
      });
    }
    final effectiveRunnerId = isRunnerValid ? state.runnerId : null;

    return DropdownButtonHideUnderline(
      child: DropdownButton2<String>(
        hint: Text(
          context.l10n.selectRunner,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
        items: items
            .map(
              (runner) => DropdownMenuItem<String>(
                value: runner.id,
                child: Text(
                  runner.name,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        value: effectiveRunnerId,
        onChanged: controller.setRunner,
        buttonStyleData: ButtonStyleData(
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
          scrollbarTheme: const ScrollbarThemeData(radius: Radius.circular(40)),
        ),
        menuItemStyleData: const MenuItemStyleData(
          height: 40,
          padding: EdgeInsets.only(left: 12, right: 12),
        ),
      ),
    );
  }
}
