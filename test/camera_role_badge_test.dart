import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/anchor/pit_camera.dart';
import 'package:frontend/feature/record/camera_page/camera_role_badge.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/widget/anchor_distance_dialog.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

class _Room extends RecordController {
  _Room(super.ref, RecordState room) {
    state = room;
  }
}

// A fresh scope each time: a scope keeps its first overrides when pumped again in place.
Widget _app(Widget child, {RecordState? room}) => ProviderScope(
  key: UniqueKey(),
  overrides: [if (room != null) recordControllerProvider.overrideWith((ref) => _Room(ref, room))],
  child: MaterialApp(
    locale: const Locale('zh'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  ),
);

RecordState _room({required int? camera, int count = 2, bool longJump = true}) => RecordState(
  roomId: 'ROOM',
  myCameraIndex: camera,
  expectedCameraCount: count,
  isLongJump: longJump,
);

void main() {
  testWidgets('the badge says what this phone films', (tester) async {
    await tester.pumpWidget(_app(const CameraRoleBadge(), room: _room(camera: 1)));
    expect(find.text('相機 2：拍沙坑・踏板'), findsOneWidget);

    await tester.pumpWidget(_app(const CameraRoleBadge(), room: _room(camera: 0)));
    await tester.pump();
    expect(find.text('相機 1：拍助跑道'), findsOneWidget);
  });

  testWidgets('no badge outside a long jump or before a position is picked', (tester) async {
    await tester.pumpWidget(_app(const CameraRoleBadge(), room: _room(camera: 1, longJump: false)));
    expect(find.textContaining('相機'), findsNothing);

    await tester.pumpWidget(_app(const CameraRoleBadge(), room: _room(camera: null)));
    await tester.pump();
    expect(find.textContaining('相機'), findsNothing);
  });

  testWidgets('the distance dialog tells the pit camera what to frame, on a landscape phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAnchorDistanceDialog(
              context: context,
              previous: null,
              asksBoardOffset: true,
              role: LongJumpCameraRole.pit,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('沙坑機：框住整個沙坑，畫面要拍到白色踏板'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
