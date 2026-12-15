import 'package:flutter/material.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The one big number (or word) of an attempt.
class ResultHeadline extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final String caption;
  final Color color;

  const ResultHeadline({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.caption,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: LongJumpColors.ink2, letterSpacing: 0.5),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1.1,
                fontFeatures: tabularDigits,
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                unit,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: LongJumpColors.ink2,
                ),
              ),
            ],
          ],
        ),
        if (caption.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            caption,
            style: const TextStyle(fontSize: 13, color: LongJumpColors.ink2, height: 1.4),
          ),
        ],
      ],
    );
  }
}

/// Why a single-camera jump shows no approach speed or strides.
class RunUpNotMeasured extends StatelessWidget {
  const RunUpNotMeasured({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(
      context.l10n.reviewRunUpNotMeasured,
      style: TextStyle(fontSize: 12, color: LongJumpColors.ink2),
    ),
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

/// The numbers behind the result and its check images, folded.
class ResultDetails extends StatelessWidget {
  final List<ResultImage> images;
  final List<(String, String)> rows;

  const ResultDetails({super.key, required this.images, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 4),
          title: Text(
            context.l10n.reviewDetailsAndImages,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: LongJumpColors.ink),
          ),
          children: [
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
                    Flexible(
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
    );
  }
}
