import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/countdown_sound.dart';

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

void main() {
  test('the usual 2-second countdown beeps twice, then plays the start tone once', () {
    final cues = CountdownCues();
    final heard = [
      for (var left = 2000; left >= -300; left -= 100) cues.next(_ms(left)),
    ].where((cue) => cue != CountdownCue.none).toList();

    expect(heard, [CountdownCue.tick, CountdownCue.tick, CountdownCue.start]);
  });

  test('a longer countdown beeps only for the last three seconds', () {
    final cues = CountdownCues();
    final heard = <int, CountdownCue>{};
    for (var left = 5000; left >= 0; left -= 100) {
      final cue = cues.next(_ms(left));
      if (cue != CountdownCue.none) heard[left] = cue;
    }

    expect(heard, {
      3000: CountdownCue.tick,
      2000: CountdownCue.tick,
      1000: CountdownCue.tick,
      0: CountdownCue.start,
    });
  });

  test('a countdown first seen well after the start (screen opened again mid-take) stays silent', () {
    final cues = CountdownCues();

    expect(cues.next(_ms(-2000)), CountdownCue.none);
    expect(cues.next(_ms(-1900)), CountdownCue.none);
  });

  test('a start reached just before the first look still plays the start tone', () {
    expect(CountdownCues().next(_ms(-200)), CountdownCue.start);
  });
}
