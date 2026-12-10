import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:frontend/entities/running_direction.dart';
import 'package:frontend/utils/locale_provider.dart';

/// 「跑步方向」 pill + dropdown (自動判斷 / 從左到右 / 從右到左), styled like the FPS selector.
///
/// [onChanged] null shows the value without letting it change (a phone that is not the host).
class RunningDirectionSelector extends StatelessWidget {
  const RunningDirectionSelector({super.key, required this.value, this.onChanged});

  final String value;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final labels = {
      RunningDirection.auto: l10n.runningDirectionAuto,
      RunningDirection.leftToRight: l10n.leftToRight,
      RunningDirection.rightToLeft: l10n.rightToLeft,
    };
    return Tooltip(
      message: l10n.runningDirectionDescription,
      child: Row(
        spacing: 16,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
              borderRadius: BorderRadius.circular(25),
            ),
            child: Text(
              l10n.runningDirection,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton2<String>(
              value: RunningDirection.normalize(value),
              items: [
                for (final direction in RunningDirection.values)
                  DropdownMenuItem<String>(
                    value: direction,
                    child: Text(
                      labels[direction]!,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: onChanged == null
                  ? null
                  : (direction) {
                      if (direction != null) onChanged!(direction);
                    },
              buttonStyleData: ButtonStyleData(
                padding: const EdgeInsets.symmetric(vertical: 4),
                width: 130,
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
      ),
    );
  }
}
