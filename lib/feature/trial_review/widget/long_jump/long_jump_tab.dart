import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/failed_attempt_view.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/long_jump_diagram_card.dart';
import 'package:frontend/feature/trial_review/widget/long_jump/measured_jump_view.dart';
import 'package:frontend/utils/api.dart';

/// The check images of a trial; the backend checks who is asking and an image URL bypasses Dio, so the
/// token rides along.
({String landing, String? takeoff}) longJumpImageUrls(
  WidgetRef ref,
  String runSessionId,
  LongJumpResult result,
) {
  final token = ref.read(authProvider).token;
  String withToken(String url) => token != null && token.isNotEmpty ? '$url?token=$token' : url;
  return (
    landing: withToken(API.runSessionLongJumpLandingImage(runSessionId)),
    takeoff: result.hasTakeoffImage
        ? withToken(API.runSessionLongJumpTakeoffImage(runSessionId))
        : null,
  );
}

/// 起跳落地 tab: what happened between the board and the sand, and how the distance was measured.
/// The result itself is in the strip above.
class LongJumpTab extends StatelessWidget {
  final LongJumpResult result;
  final String? imageUrl;

  /// Zoomed take-off board (foul evidence); null when the board was not found.
  final String? takeoffImageUrl;

  const LongJumpTab({super.key, required this.result, this.imageUrl, this.takeoffImageUrl});

  @override
  Widget build(BuildContext context) {
    final failure = result.failure;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LongJumpDiagramCard(result: result),
        if (result.jumped)
          MeasuredJumpView(result: result, imageUrl: imageUrl, takeoffImageUrl: takeoffImageUrl)
        else if (failure != null)
          FailedAttemptView(failure: failure, imageUrl: imageUrl),
      ],
    );
  }
}
