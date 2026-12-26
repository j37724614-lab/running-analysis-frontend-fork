import 'package:flutter/material.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/jump_diagram.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/result_parts.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Card around the jump diagram, drawn in the same direction as the pit camera video.
class LongJumpDiagramCard extends StatelessWidget {
  final LongJumpResult result;

  const LongJumpDiagramCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final r = result;
    final Widget? diagram = r.jumped && r.officialM != null
        ? JumpDiagram.forJump(r)
        : (r.failure != null && r.failure!.contacts.isNotEmpty
              ? JumpDiagram.forFailure(r.failure!, mirror: r.runsLeft)
              : null);
    if (diagram == null) return const SizedBox.shrink();
    return LongJumpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text(
                context.l10n.reviewJumpDiagram,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: LongJumpColors.ink,
                ),
              ),
              Text(
                context.l10n.reviewDiagramSubtitle,
                style: const TextStyle(fontSize: 11, color: LongJumpColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          diagram,
        ],
      ),
    );
  }
}
