import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/anchor/pit_camera.dart';
import 'package:frontend/feature/record/room/camera_position_label.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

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

  group('camera role labels', () {
    LongJumpCameraRole? role(int? index, int count, {bool longJump = true}) =>
        longJumpCameraRole(isLongJump: longJump, cameraIndex: index, cameraCount: count);
    final zh = lookupAppLocalizations(const Locale('zh'));
    String name(int index, int count, {bool longJump = true}) =>
        cameraPositionName(zh, index, role: role(index, count, longJump: longJump));

    test('two cameras: 相機 1 films the runway, 相機 2 the pit and the board', () {
      expect(name(0, 2), '相機 1（助跑道）');
      expect(name(1, 2), '相機 2（沙坑・踏板）');
    });

    test('one camera: it films the pit and the board', () {
      expect(name(0, 1), '相機 1（沙坑・踏板）');
    });

    test('three cameras: only the last one films the pit', () {
      expect(
        [for (var i = 0; i < 3; i++) role(i, 3)],
        [LongJumpCameraRole.runway, LongJumpCameraRole.runway, LongJumpCameraRole.pit],
      );
    });

    test('the role agrees with the pit-camera rule', () {
      for (var count = 1; count <= 4; count++) {
        for (var i = 0; i < count; i++) {
          expect(role(i, count) == LongJumpCameraRole.pit, pit(i, count), reason: '$i of $count');
        }
      }
    });

    test('no role outside a long jump, before a position is picked, or past the room size', () {
      expect(name(1, 2, longJump: false), '相機 2');
      expect(role(null, 2), isNull);
      expect(role(2, 2), isNull);
      expect(role(0, 0), isNull);
    });
  });
}
