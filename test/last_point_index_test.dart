import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/playback/widget/graph_list_view.dart';

void main() {
  // 12/21 14:04: the playback video is 12.95 s (runway camera 0–6.33 s, pit camera after); the
  // speed chart has only the runway camera's first 3.68 s, the angle charts the whole 12.94 s.
  final speedTimes = [for (var i = 0; i < 200; i++) i * 3.68 / 199];
  final angleTimes = [for (var i = 0; i < 200; i++) i * 12.94 / 199];

  test('the chart point follows the video time, not the share of the whole video', () {
    final index = lastPointIndexAt(speedTimes, const Duration(milliseconds: 1840));
    expect(speedTimes[index], closeTo(1.84, 0.02));
  });

  test('past the chart (pit camera), the speed cursor stays on the last point', () {
    expect(lastPointIndexAt(speedTimes, const Duration(milliseconds: 3700)), speedTimes.length - 1);
    expect(lastPointIndexAt(speedTimes, const Duration(seconds: 9)), speedTimes.length - 1);
  });

  test('an angle chart over the whole video keeps following into the pit camera', () {
    final index = lastPointIndexAt(angleTimes, const Duration(seconds: 9));
    expect(angleTimes[index], closeTo(9.0, 0.07));
  });

  test('at the start the first point is shown', () {
    expect(lastPointIndexAt(speedTimes, Duration.zero), 0);
  });

  test('before a chart that starts late, no point has been played', () {
    expect(lastPointIndexAt(const [0.5, 1.0], const Duration(milliseconds: 200)), -1);
  });

  test('an empty chart has no point played', () {
    expect(lastPointIndexAt(const [], const Duration(seconds: 5)), -1);
  });
}
