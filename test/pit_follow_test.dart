import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/trial_review/widget/pit_follow.dart';

Duration ms(int value) => Duration(milliseconds: value);

void main() {
  // 12/21 14:17 (d3d67eb3): the toe-off is 3.535 s into the runway review video and 1.600 s into the
  // pit one, whose video is 4.42 s long.
  const follow = PitFollow(
    leader: 0,
    leaderAt: Duration(milliseconds: 3535),
    follower: 1,
    followerAt: Duration(milliseconds: 1600),
  );
  final end = ms(4420);

  test('the pit camera waits on the frame half a second before the toe-off', () {
    expect(follow.start, ms(1100));
    expect(follow.frameAt(Duration.zero, end), (position: ms(1100), playing: false));
    expect(follow.frameAt(ms(3034), end), (position: ms(1100), playing: false));
  });

  test('from there it shows the same moment as the runway camera', () {
    expect(follow.frameAt(ms(3035), end), (position: ms(1100), playing: true));
    expect(follow.frameAt(ms(3535), end), (position: ms(1600), playing: true));
    expect(follow.frameAt(ms(4035), end), (position: ms(2100), playing: true));
  });

  test('it stops on its last frame when its video ends first', () {
    expect(follow.frameAt(ms(6355), end), (position: end, playing: false));
    expect(follow.frameAt(ms(9000), end), (position: end, playing: false));
  });

  test('a pit-camera moment maps back to the runway camera, never before its start', () {
    expect(follow.leaderTimeAt(ms(2100)), ms(4035));
    expect(follow.leaderTimeAt(Duration.zero), ms(1935));
    const early = PitFollow(
      leader: 0,
      leaderAt: Duration(milliseconds: 500),
      follower: 1,
      followerAt: Duration(milliseconds: 1800),
    );
    expect(early.leaderTimeAt(Duration.zero), Duration.zero);
  });

  test('a toe-off near the start of the pit video starts the pit camera at 0', () {
    const near = PitFollow(
      leader: 0,
      leaderAt: Duration(milliseconds: 3535),
      follower: 1,
      followerAt: Duration(milliseconds: 200),
    );
    expect(near.start, Duration.zero);
    expect(near.frameAt(ms(3335), end), (position: Duration.zero, playing: true));
  });
}
