import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/anchor/pit_camera.dart';

void main() {
  bool pit(int? index, int? count, {bool longJump = true}) =>
      isLongJumpPitCamera(isLongJump: longJump, cameraIndex: index, cameraCount: count);

  test('one camera: it is the pit camera', () {
    expect(pit(0, 1), isTrue);
  });

  test('two cameras: only the last one is the pit camera, the first frames the runway', () {
    expect(pit(0, 2), isFalse);
    expect(pit(1, 2), isTrue);
  });

  test('not a long jump, or the camera count unknown: no pit camera', () {
    expect(pit(0, 1, longJump: false), isFalse);
    expect(pit(1, null), isFalse);
    expect(pit(null, 2), isFalse);
  });
}
