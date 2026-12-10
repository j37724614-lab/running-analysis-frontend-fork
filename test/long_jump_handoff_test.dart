import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/long_jump_result.dart';

void main() {
  test('the camera hand-off is read from the result', () {
    final result = LongJumpResult.fromJson({
      'status': 'jump',
      'handoff_video_times': {'from_camera': 0, 'from_time_s': 0.6667, 'to_camera': 1, 'to_time_s': 1.3667},
    });
    expect(result.handoff, isNotNull);
    expect(result.handoff!.fromCamera, 0);
    expect(result.handoff!.toCamera, 1);
    expect(result.handoff!.fromTimeS, closeTo(0.6667, 1e-9));
    expect(result.handoff!.toTimeS, closeTo(1.3667, 1e-9));
  });

  test('no hand-off when the result has none or it is incomplete', () {
    expect(LongJumpResult.fromJson({'status': 'jump'}).handoff, isNull);
    expect(
      LongJumpResult.fromJson({
        'status': 'jump',
        'handoff_video_times': {'from_camera': 0, 'to_camera': 1},
      }).handoff,
      isNull,
    );
  });
}
