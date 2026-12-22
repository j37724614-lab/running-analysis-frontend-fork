// The parts of the upload dialog that its guided tour shows too.
import 'package:flutter/material.dart';
import 'package:frontend/feature/anchor/anchor_widgets.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:frontend/utils/touch_layout.dart';

class AnchorDialogHeader extends StatelessWidget {
  const AnchorDialogHeader({super.key, required this.cameraNumber, required this.onClose});

  /// 1 for the first camera.
  final int cameraNumber;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColorDark,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Row(
        children: [
          const Icon(Icons.my_location, color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.anchorDialogTitle(cameraNumber),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close, color: Colors.white70),
            tooltip: l10n.close,
          ),
        ],
      ),
    );
  }
}

/// One bar for each corner; the placed ones are filled.
class AnchorProgressBar extends StatelessWidget {
  const AnchorProgressBar({super.key, required this.placed});

  /// How many points are placed.
  final int placed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: List.generate(4, (i) {
          final done = i < placed;
          final active = i == placed;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 5,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: done
                    ? anchorColors[i]
                    : active
                    ? anchorColors[i].withValues(alpha: 0.45)
                    : Colors.white12,
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// "Drag to adjust" in the corner of the picture.
class AnchorDragHint extends StatelessWidget {
  const AnchorDragHint({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.open_with, size: 12, color: Colors.white70),
        const SizedBox(width: 4),
        Text(
          context.l10n.dragToAdjust,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    ),
  );
}

class AnchorDistanceField extends StatelessWidget {
  const AnchorDistanceField({
    super.key,
    required this.label,
    required this.controller,
    required this.icon,
    required this.color,
    this.hint = '0.00',
    this.helper,
    this.error,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final IconData icon;
  final Color color;
  final String hint;
  final String? helper;
  final String? error;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            isDense: true,
            prefixIcon: Icon(icon, size: 18, color: color),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
            helperText: helper,
            helperMaxLines: 2,
            helperStyle: const TextStyle(color: Colors.white54, fontSize: 11),
            errorText: error,
          ),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// On a touch screen: a button for each point, to choose the one the next touch places.
class AnchorPointButtons extends StatelessWidget {
  const AnchorPointButtons({
    super.key,
    required this.isPlaced,
    required this.selected,
    required this.onSelect,
  });

  /// Whether point i (0-5) is placed: ticked on its button.
  final bool Function(int i) isPlaced;
  final int? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final int columns = width < 260 ? 1 : (width < 520 ? 2 : 3);
        final rows = <Widget>[];
        for (int r = 0; r < 6; r += columns) {
          if (r > 0) {
            rows.add(const SizedBox(height: 8));
          }
          rows.add(
            Row(
              spacing: 8,
              children: List.generate(columns, (c) {
                final idx = r + c;
                if (idx >= 6) return const Expanded(child: SizedBox.shrink());
                return Expanded(child: _button(context, idx));
              }),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.selectAnchorToMark,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            ...rows,
          ],
        );
      },
    );
  }

  Widget _button(BuildContext context, int i) {
    final labels = anchorLabels(context);
    final isSet = isPlaced(i);
    final isActive = selected == i;
    final color = anchorColors[i];
    final isAvailable = i < 4 || isPlaced(3); // 5 and 6 come with the fourth corner

    return Opacity(
      opacity: isAvailable ? 1.0 : 0.4,
      child: InkWell(
        onTap: isAvailable ? () => onSelect(i) : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: isActive
                ? color.withValues(alpha: 0.25)
                : (isSet ? color.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.03)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive ? color : (isSet ? color.withValues(alpha: 0.4) : Colors.white12),
              width: isActive ? 2 : 1.5,
            ),
            boxShadow: isActive
                ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 8, spreadRadius: 1)]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSet ? color : Colors.transparent,
                  border: Border.all(
                    color: isSet ? Colors.white : color.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: isSet
                    ? const Icon(Icons.check, size: 10, color: Colors.white)
                    : Text(
                        '${i + 1}',
                        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    style: TextStyle(
                      color: isActive ? Colors.white : (isSet ? Colors.white70 : Colors.white30),
                      fontSize: 13,
                      fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What to do, and the four corners with a tick for each placed one.
class AnchorGuide extends StatelessWidget {
  const AnchorGuide({super.key, required this.placed, this.dragged});

  final int placed;
  final int? dragged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final labels = anchorLabels(context);
    final isMobile = isTouchLayout(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.white54, size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isMobile ? l10n.guideDescriptionMobile : l10n.guideDescription,
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              Widget buildStep(int i) => _GuideStep(
                index: i + 1,
                label: labels[i],
                color: anchorColors[i],
                done: i < placed,
                active: i == dragged,
              );

              if (constraints.maxWidth < 480) {
                return Column(
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(child: buildStep(0)),
                        Expanded(child: buildStep(1)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(child: buildStep(2)),
                        Expanded(child: buildStep(3)),
                      ],
                    ),
                  ],
                );
              }

              return Row(
                spacing: 8,
                children: List.generate(4, (i) => Expanded(child: buildStep(i))),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _GuideStep extends StatelessWidget {
  final int index;
  final String label;
  final Color color;
  final bool done;
  final bool active;

  const _GuideStep({
    required this.index,
    required this.label,
    required this.color,
    required this.done,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: active ? 30 : 26,
          height: active ? 30 : 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? color : Colors.transparent,
            border: Border.all(
              color: done || active ? color : color.withValues(alpha: 0.35),
              width: active ? 2.5 : 1.5,
            ),
            boxShadow: active
                ? [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 8, spreadRadius: 1)]
                : null,
          ),
          alignment: Alignment.center,
          child: done
              ? const Icon(Icons.check, size: 14, color: Colors.white)
              : Text(
                  '$index',
                  style: TextStyle(
                    color: color.withValues(alpha: 0.7),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: TextStyle(
                color: done || active ? color : Colors.white38,
                fontSize: 11,
                fontFamily: 'NotoSansTC',
                fontWeight: active ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
