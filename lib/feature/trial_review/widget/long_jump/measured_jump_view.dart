import 'package:flutter/material.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_style.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/phase_bar.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/result_parts.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The details of a jump with its distance, valid or foul.
class MeasuredJumpView extends StatelessWidget {
  final LongJumpResult result;
  final String? imageUrl;
  final String? takeoffImageUrl;

  const MeasuredJumpView({super.key, required this.result, this.imageUrl, this.takeoffImageUrl});

  @override
  Widget build(BuildContext context) {
    final r = result;
    final imageUrl = this.imageUrl;
    // The buttons under the video show the event times; without them they go under the bar.
    final showTimes = r.videoTimes == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (r.isFoul && takeoffImageUrl != null)
          LongJumpCard(
            child: EvidenceImage(
              title: context.l10n.reviewTakeoffEvidence,
              caption: r.takeoff?.partialBoard ?? false
                  ? context.l10n.reviewFoulPartialCaption
                  : context.l10n.reviewFoulCaption,
              imageUrl: takeoffImageUrl!,
            ),
          ),
        // both phases must be real durations for a to-scale bar
        if (r.contactTimeS != null &&
            r.flightTimeS != null &&
            r.contactTimeS! >= 0 &&
            r.flightTimeS! > 0)
          LongJumpCard(
            child: PhaseBar(
              contactS: r.contactTimeS!,
              flightS: r.flightTimeS!,
              td: showTimes ? r.boardContact : null,
              to: showTimes ? r.toeOff : null,
              landing: showTimes ? r.sandLanding : null,
            ),
          ),
        if (r.officialM != null || r.actualM != null || r.contactPartTrial != null)
          LongJumpCard(
            child: ResultDetails(
              images: imageUrl == null || r.officialM == null
                  ? const []
                  : _images(context.l10n, landingImageUrl: imageUrl),
              rows: _detailRows(context.l10n),
            ),
          ),
      ],
    );
  }

  List<ResultImage> _images(AppLocalizations l10n, {required String landingImageUrl}) {
    final r = result;
    return [
      if (!r.isFoul && takeoffImageUrl != null)
        (
          l10n.reviewTakeoffImage,
          r.takeoff?.partialBoard ?? false ? l10n.reviewPartialCaption : l10n.reviewBoardCaption,
          takeoffImageUrl!,
        ),
      (l10n.reviewLandingImage, l10n.reviewLandingCaption, landingImageUrl),
    ];
  }

  List<(String, String)> _detailRows(AppLocalizations l10n) {
    final r = result;
    final landingMethod = switch (r.landingSource) {
      'segmentation' => l10n.reviewPersonSegmentation,
      'heel' => l10n.reviewKeypointEstimate,
      _ => null,
    };
    return [
      (l10n.reviewActualFromToe, shownMetres(r.actualM)),
      (l10n.reviewOfficialFromLine, shownMetres(r.officialM)),
      if (r.actualSource != null)
        (
          l10n.reviewToeReference,
          r.actualSource == 'pit_homography' ? l10n.reviewPitScaleNoBoard : l10n.reviewBoardScale,
        ),
      (l10n.reviewDistanceIntoPit, shownMetres(r.landingIntoPitM)),
      (l10n.reviewBoardToPit, shownMetres(r.boardOffsetM)),
      if (r.takeoff?.toeToLineM != null && !r.takeoff!.partialBoard)
        (l10n.reviewToeDistanceBoard, shownSignedCm(l10n, r.takeoff!.toeToLineM!)),
      if (r.takeoff?.toeToLineMPit != null)
        (l10n.reviewToeDistancePit, shownSignedCm(l10n, r.takeoff!.toeToLineMPit!)),
      if (r.takeoff?.partialBoard ?? false)
        (l10n.reviewLineReference, l10n.reviewVisibleBoardStrip),
      if (r.takeoff?.boardLineToPitEdgeM != null)
        (l10n.reviewDetectedBoardToPit, shownMetres(r.takeoff!.boardLineToPitEdgeM)),
      if (landingMethod != null) (l10n.reviewLandingReference, landingMethod),
      if (r.contactPartTrial != null)
        (l10n.reviewLandingBodyPart, _contactPart(l10n, r.contactPartTrial!)),
    ];
  }
}

/// The body part that touched the sand first, marked when it is only estimated.
String _contactPart(AppLocalizations l10n, LandingContactTrial trial) {
  final part = switch (trial.bodyPart) {
    'foot' => l10n.reviewContactFoot,
    'buttocks' => l10n.reviewContactButtocks,
    'hand' => l10n.reviewContactHand,
    'knee' => l10n.reviewContactKnee,
    'elbow' => l10n.reviewContactElbow,
    'shoulder' => l10n.reviewContactShoulder,
    _ => l10n.reviewContactUnknown,
  };
  return trial.evidence == 'tracked_contact' ? l10n.reviewEstimatedPart(part) : part;
}
