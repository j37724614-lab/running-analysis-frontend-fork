import 'package:flutter/material.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';

/// One number in a [KpiGrid].
class Kpi {
  final String label;
  final String value;
  final String unit;
  final String note;
  final Color color;

  /// Tapping the tile opens its detail (null: not tappable).
  final VoidCallback? onTap;

  const Kpi({
    required this.label,
    required this.value,
    required this.unit,
    required this.note,
    this.color = LongJumpColors.ink,
    this.onTap,
  });
}

class KpiGrid extends StatelessWidget {
  final List<Kpi> tiles;

  const KpiGrid({super.key, required this.tiles});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final columns = constraints.maxWidth >= 520 ? tiles.length : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles)
              SizedBox(
                width: width,
                child: _KpiTile(tile: tile),
              ),
          ],
        );
      },
    );
  }
}

class _KpiTile extends StatelessWidget {
  final Kpi tile;

  const _KpiTile({required this.tile});

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: LongJumpColors.tile,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LongJumpColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tile.label,
                  style: const TextStyle(fontSize: 12, color: LongJumpColors.ink2),
                ),
              ),
              if (tile.onTap != null)
                const Icon(Icons.chevron_right, size: 16, color: LongJumpColors.muted),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                tile.value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: tile.color,
                  fontFeatures: tabularDigits,
                ),
              ),
              const SizedBox(width: 3),
              Text(tile.unit, style: const TextStyle(fontSize: 12, color: LongJumpColors.ink2)),
            ],
          ),
          Text(tile.note, style: const TextStyle(fontSize: 11, color: LongJumpColors.muted)),
        ],
      ),
    );
    if (tile.onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(12), onTap: tile.onTap, child: box),
    );
  }
}
