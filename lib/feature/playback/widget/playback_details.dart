import 'package:flutter/material.dart';

/// The wide playback page's details: the video, its information and the actions on the left, the
/// charts on the right, and a comparison report across both above them. Fixed columns, so a part
/// that is tall or still loading never moves another (a masonry grid put the charts under the
/// video whenever the heights came out differently).
class PlaybackDetails extends StatelessWidget {
  const PlaybackDetails({
    super.key,
    this.comparison,
    required this.video,
    required this.charts,
    required this.info,
    required this.actions,
  });

  static const double _spacing = 12;

  /// The Server / Local comparison of this take, when it has one: across both columns, on top.
  final Widget? comparison;
  final Widget video;
  final Widget charts;
  final Widget info;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    final columns = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              video,
              const SizedBox(height: _spacing),
              info,
              const SizedBox(height: _spacing),
              actions,
            ],
          ),
        ),
        const SizedBox(width: _spacing),
        Expanded(child: charts),
      ],
    );
    final comparison = this.comparison;
    if (comparison == null) return columns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        comparison,
        const SizedBox(height: _spacing),
        columns,
      ],
    );
  }
}
