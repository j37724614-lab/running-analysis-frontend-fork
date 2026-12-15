import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/jump_diagram.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Card around the jump diagram, drawn in the same direction as the pit camera video.
class LongJumpDiagramCard extends ConsumerWidget {
  final String runSessionId;

  const LongJumpDiagramCard({super.key, required this.runSessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(longJumpResultProvider(runSessionId)).value;
    if (r == null) return const SizedBox.shrink();
    final Widget? diagram = r.jumped && r.officialM != null
        ? JumpDiagram.forJump(r)
        : (r.failure != null && r.failure!.contacts.isNotEmpty
              ? JumpDiagram.forFailure(r.failure!, mirror: r.runsLeft)
              : null);
    if (diagram == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LongJumpColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                context.l10n.reviewJumpDiagram,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: LongJumpColors.ink,
                ),
              ),
              const Spacer(),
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
