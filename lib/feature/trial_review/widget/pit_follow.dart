/// The pit camera shown under the runway camera, playing the same moment.
///
/// The hand-off gives one shared moment, the toe-off: [leaderAt] in the runway camera's review video
/// and [followerAt] in the pit camera's. Both videos play in real time, so any other moment is the
/// same distance from it. The pit camera starts [lead] before the toe-off and holds that frame until
/// the runway camera gets there.
class PitFollow {
  final int leader;
  final Duration leaderAt;
  final int follower;
  final Duration followerAt;

  /// How long before the toe-off the pit camera starts.
  static const Duration lead = Duration(milliseconds: 500);

  const PitFollow({
    required this.leader,
    required this.leaderAt,
    required this.follower,
    required this.followerAt,
  });

  /// Where the pit camera starts: [lead] before the toe-off, never before its video starts.
  Duration get start => followerAt > lead ? followerAt - lead : Duration.zero;

  /// The pit-camera moment of a runway-camera position, unclamped.
  Duration followerTimeAt(Duration leaderPosition) => leaderPosition - leaderAt + followerAt;

  /// The runway-camera moment of a pit-camera position, never before 0.
  Duration leaderTimeAt(Duration followerPosition) {
    final time = followerPosition - followerAt + leaderAt;
    return time < Duration.zero ? Duration.zero : time;
  }

  /// What the pit camera shows at a runway-camera position: the same moment within [start, end],
  /// otherwise held at the nearer of the two. [playing] is whether that moment is inside them.
  ({Duration position, bool playing}) frameAt(Duration leaderPosition, Duration end) {
    final time = followerTimeAt(leaderPosition);
    if (time < start) return (position: start, playing: false);
    if (time >= end) return (position: end, playing: false);
    return (position: time, playing: true);
  }
}
