// ignore_for_file: depend_on_referenced_packages, invalid_use_of_protected_member
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/upload/widget/upload_all_view.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_record_channel.dart';
import 'helpers/record_camera_page.dart';

/// A room whose only camera is this host phone, the one shape Local recording supports.
RecordState _singlePhoneRoom(RecordState state, {required bool isLongJump}) => state.copyWith(
  expectedCameraCount: 1,
  myCameraIndex: 0,
  runnerId: 'r1',
  members: [RecordMember(id: 'host-1', cameraIndex: 0, isReady: true, isMaster: true)],
  analysisMode: AnalysisMode.local,
  isLongJump: isLongJump,
);

final _modesOffered = [
  localAnalysisFeatureEnabledProvider.overrideWithValue(true),
  compareAnalysisFeatureEnabledProvider.overrideWithValue(true),
];

AnalysisMode _selectedMode(WidgetTester tester) =>
    tester.widget<SegmentedButton<AnalysisMode>>(_modeButton).selected.single;

bool _longJumpIsOn(WidgetTester tester) => tester.widget<SwitchListTile>(_longJumpSwitch).value;

final _modeButton = find.byType(SegmentedButton<AnalysisMode>);
final _longJumpSwitch = find.widgetWithText(SwitchListTile, '跳遠模式');

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder, warnIfMissed: false);
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _openUploadPage(WidgetTester tester, {List<Override>? overrides}) async {
  tester.view.physicalSize = const Size(1600, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...overrides ?? _modesOffered,
        backendProvider.overrideWithValue(FakeBackendRepo()),
      ],
      child: const MaterialApp(
        locale: Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: UploadAllView())),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a long jump does not start recording in Local mode and says why', () {
    fakeAsync((async) {
      final room = RecordHarness()..hostRoom(async);
      room.controller.state = _singlePhoneRoom(room.state, isLongJump: true);

      room.controller.startRecording();
      async.flushMicrotasks();

      expect(room.channel.sentData('startRecording'), isEmpty);
      expect(room.state.error, 'longJumpServerOnly');
      room.container.dispose();
    });
  });

  test('a run still starts recording in Local mode', () {
    fakeAsync((async) {
      final room = RecordHarness()..hostRoom(async);
      room.controller.state = _singlePhoneRoom(room.state, isLongJump: false);

      room.controller.startRecording();
      async.flushMicrotasks();

      expect(room.channel.sentData('startRecording').single['analysisMode'], 'local');
      room.container.dispose();
    });
  });

  group('Upload All', () {
    testWidgets('a long jump cannot be switched to Local or Compare', (tester) async {
      await _openUploadPage(tester);
      await _tap(tester, _longJumpSwitch);
      expect(_longJumpIsOn(tester), isTrue);

      for (final mode in ['Local', 'Compare']) {
        await _tap(tester, find.text(mode));
        expect(_selectedMode(tester), AnalysisMode.server, reason: mode);
      }
      expect(find.textContaining('跳遠目前只支援 Server 分析'), findsOneWidget);
    });

    testWidgets('long jump cannot be switched on in Local or Compare mode', (tester) async {
      await _openUploadPage(tester);

      for (final mode in ['Local', 'Compare']) {
        await _tap(tester, find.text(mode));
        await _tap(tester, _longJumpSwitch);
        expect(_longJumpIsOn(tester), isFalse, reason: mode);
      }
      await _tap(tester, find.text('Server'));
      await _tap(tester, _longJumpSwitch);
      expect(_longJumpIsOn(tester), isTrue);
    });
  });

  group('recording page', () {
    /// Opens the page of a room whose only camera is this phone.
    Future<RecordCameraPage> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1600, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final page = RecordCameraPage(tester, showsRoom: true, overrides: _modesOffered);
      final host = readyHost();
      await page.open(host.copyWith(expectedCameraCount: 1, members: [host.members.first]));
      return page;
    }

    testWidgets('a long jump cannot be switched to Local', (tester) async {
      final page = await open(tester);
      expect(find.text(page.l10n.longJumpServerOnly), findsNothing);
      await _tap(tester, _longJumpSwitch);
      expect(page.state.isLongJump, isTrue);

      await _tap(tester, find.text('Local'));

      expect(page.state.analysisMode, AnalysisMode.server);
      expect(find.text(page.l10n.longJumpServerOnly), findsOneWidget);
      await page.close();
    });

    testWidgets('long jump cannot be switched on in Local mode', (tester) async {
      final page = await open(tester);
      await _tap(tester, find.text('Local'));
      expect(page.state.analysisMode, AnalysisMode.local);

      await _tap(tester, _longJumpSwitch);

      expect(page.state.isLongJump, isFalse);
      await page.close();
    });

    testWidgets('a refused start is explained in words', (tester) async {
      final page = await open(tester);
      // a combination the page does not offer, as an older host's phone can leave it
      await page.change(
        (state) => state.copyWith(analysisMode: AnalysisMode.local, isLongJump: true),
      );
      final shownBefore = find.text(page.l10n.longJumpServerOnly).evaluate().length;

      page.room.controller.startRecording();
      await page.settle();

      expect(find.text(page.l10n.longJumpServerOnly), findsNWidgets(shownBefore + 1));
      await page.close();
    });

    testWidgets('a long jump left on in Local mode can be switched off', (tester) async {
      final page = await open(tester);
      await page.change(
        (state) => state.copyWith(analysisMode: AnalysisMode.local, isLongJump: true),
      );

      await _tap(tester, _longJumpSwitch);

      expect(page.state.isLongJump, isFalse);
      await page.close();
    });
  });

  group('phones with and without Local analysis', () {
    test('one without it that takes over from a Local host records on the server', () {
      fakeAsync((async) {
        final room = RecordHarness()..joinAsCamera(async);
        room.channel.fromServer('startRecording', {'runnerId': 'r1', 'analysisMode': 'local'});
        room.channel.fromServer('stopRecording', {});
        async.flushMicrotasks();

        room.channel.fromServer('controlGranted', {});
        async.flushMicrotasks();

        expect(room.state.analysisMode, AnalysisMode.server);
        room.container.dispose();
      });
    });

    test('one with it that takes over keeps the mode', () {
      fakeAsync((async) {
        final room = RecordHarness(overrides: _modesOffered)..joinAsCamera(async);
        room.channel.fromServer('startRecording', {'runnerId': 'r1', 'analysisMode': 'local'});
        async.flushMicrotasks();

        room.channel.fromServer('controlGranted', {});
        async.flushMicrotasks();

        expect(room.state.analysisMode, AnalysisMode.local);
        room.container.dispose();
      });
    });

    testWidgets('without it the upload page offers no modes and long jump works', (tester) async {
      await _openUploadPage(tester, overrides: const []);

      expect(_modeButton, findsNothing);
      expect(find.textContaining('跳遠目前只支援'), findsNothing);
      await _tap(tester, _longJumpSwitch);
      expect(_longJumpIsOn(tester), isTrue);
    });
  });
}
