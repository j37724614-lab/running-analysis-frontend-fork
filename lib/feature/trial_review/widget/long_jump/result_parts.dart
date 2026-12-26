import 'package:flutter/material.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/utils/locale_provider.dart';

/// Card shell of the long-jump sections in the analysis tabs.
class LongJumpCard extends StatelessWidget {
  final Widget child;

  const LongJumpCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: LongJumpColors.line),
      ),
      child: Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 14), child: child),
    ),
  );
}

/// Why a single-camera jump shows no approach speed or strides.
class RunUpNotMeasured extends StatelessWidget {
  const RunUpNotMeasured({super.key});

  @override
  Widget build(BuildContext context) => Text(
    context.l10n.reviewRunUpNotMeasured,
    style: TextStyle(fontSize: 12, color: LongJumpColors.ink2),
  );
}

/// A titled check image shown open (not collapsed): the evidence of a verdict.
class EvidenceImage extends StatelessWidget {
  final String title;
  final String caption;
  final String imageUrl;

  const EvidenceImage({
    super.key,
    required this.title,
    required this.caption,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: LongJumpColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Container(
              height: 60,
              alignment: Alignment.center,
              color: LongJumpColors.tile,
              child: Text(
                context.l10n.reviewImageFailed,
                style: TextStyle(fontSize: 12, color: LongJumpColors.muted),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          caption,
          style: const TextStyle(fontSize: 11, color: LongJumpColors.muted, height: 1.4),
        ),
      ],
    );
  }
}

typedef ResultImage = (String title, String caption, String url);

/// The numbers behind the result, and its check images folded under them.
class ResultDetails extends StatelessWidget {
  final List<ResultImage> images;
  final List<(String, String)> rows;

  const ResultDetails({super.key, required this.images, required this.rows});

  @override
  Widget build(BuildContext context) {
    const titleStyle = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: LongJumpColors.ink,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rows.isNotEmpty) ...[
          Text(context.l10n.reviewMeasurements, style: titleStyle),
          const SizedBox(height: 6),
        ],
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(fontSize: 12, color: LongJumpColors.ink2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 12,
                      color: LongJumpColors.ink,
                      fontFeatures: tabularDigits,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (images.isNotEmpty)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 4),
              title: Text(context.l10n.reviewCheckImages, style: titleStyle),
              children: [
                for (final (title, caption, url) in images) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '$title · $caption',
                      style: const TextStyle(fontSize: 11, color: LongJumpColors.muted),
                    ),
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      url,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
