import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/my_room.dart';
import 'package:frontend/feature/record/widget/my_rooms_section.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

MyRoom _room(String id, {int cameras = 3, List<int> taken = const [], bool recording = false}) =>
    MyRoom(
      roomId: id,
      expectedCameraCount: cameras,
      connectedDeviceCount: taken.length + 1,
      occupiedCameraIndexes: taken,
      isRecording: recording,
    );

Future<void> _pump(
  WidgetTester tester,
  Future<List<MyRoom>> Function() load, {
  ValueChanged<MyRoom>? onSelect,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('zh'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: MyRoomsSection(load: load, onSelect: onSelect ?? (_) {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('reads the server summary of a room', () {
    final room = MyRoom.fromJson({
      'roomId': 'K7Q2XA',
      'expectedCameraCount': 3,
      'connectedDeviceCount': 2,
      'occupiedCameraIndexes': [0, 2],
      'recordingStatus': 'recording',
    });
    expect(room.roomId, 'K7Q2XA');
    expect(room.isTaken(2), isTrue);
    expect(room.isTaken(1), isFalse);
    expect(room.isRecording, isTrue);
  });

  test('the first free camera position skips the taken ones', () {
    expect(_room('A', taken: [0, 1]).firstFreeCameraIndex, 2);
    expect(_room('A', taken: [1]).firstFreeCameraIndex, 0);
    expect(_room('A', cameras: 2, taken: [0, 1]).firstFreeCameraIndex, isNull);
  });

  testWidgets('lists the rooms with how many camera positions are taken', (tester) async {
    await _pump(
      tester,
      () async => [
        _room('K7Q2XA', taken: [0]),
      ],
    );

    expect(find.text('房間號碼: K7Q2XA'), findsOneWidget);
    expect(find.text('已分配相機: 1/3'), findsOneWidget);
  });

  testWidgets('tapping a room picks it', (tester) async {
    MyRoom? picked;
    await _pump(tester, () async => [_room('K7Q2XA')], onSelect: (room) => picked = room);

    await tester.tap(find.text('房間號碼: K7Q2XA'));

    expect(picked?.roomId, 'K7Q2XA');
  });

  testWidgets('a room that is recording cannot be picked', (tester) async {
    MyRoom? picked;
    await _pump(
      tester,
      () async => [_room('K7Q2XA', recording: true)],
      onSelect: (room) => picked = room,
    );

    await tester.tap(find.text('房間號碼: K7Q2XA'));

    expect(picked, isNull);
  });

  testWidgets('says so when there is no open room, and the refresh button asks again', (
    tester,
  ) async {
    var calls = 0;
    await _pump(tester, () async {
      calls++;
      return calls == 1 ? <MyRoom>[] : [_room('NEW123')];
    });
    expect(find.text('目前沒有您建立的活動中房間'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();

    expect(find.text('房間號碼: NEW123'), findsOneWidget);
  });
}
