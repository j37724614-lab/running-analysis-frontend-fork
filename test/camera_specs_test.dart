import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/camera_specs/camera_specs.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/widget/camera_specs_line.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

Future<void> _pump(WidgetTester tester, CameraSpecs specs, {int? expectedFps}) => tester.pumpWidget(
  MaterialApp(
    locale: const Locale('zh'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: CameraSpecsLine(specs: specs, expectedFps: expectedFps),
    ),
  ),
);

void main() {
  test('resolution is named by its short side, in either orientation', () {
    expect(const CameraSpecs(width: 1920, height: 1080).resolutionLabel, '1080p');
    expect(const CameraSpecs(width: 720, height: 1280).resolutionLabel, '720p');
    expect(const CameraSpecs(width: 640, height: 480).resolutionLabel, '480p');
    expect(const CameraSpecs(width: 1200, height: 1600).resolutionLabel, '1600×1200');
    expect(const CameraSpecs(fps: 60).resolutionLabel, '');
  });

  test('only a clearly different reported frame rate counts as a mismatch', () {
    expect(const CameraSpecs(fps: 30).fpsDiffersFrom(60), isTrue);
    expect(const CameraSpecs(fps: 60).fpsDiffersFrom(30), isTrue);
    expect(const CameraSpecs(fps: 59).fpsDiffersFrom(60), isFalse);
    expect(const CameraSpecs(fps: 60).fpsDiffersFrom(60), isFalse);
    expect(const CameraSpecs().fpsDiffersFrom(60), isFalse);
  });

  test('room members carry the specs the server relays', () {
    final member = RecordMember.fromJson({
      'id': 'm1',
      'cameraSpecs': {'width': 1920, 'height': 1080, 'fps': 29.97},
    });
    expect(member.cameraSpecs!.toJson(), {'width': 1920, 'height': 1080, 'fps': 30});
    expect(RecordMember.fromJson({'id': 'm2', 'cameraSpecs': null}).cameraSpecs, isNull);
  });

  testWidgets('shows resolution and frame rate', (tester) async {
    await _pump(tester, const CameraSpecs(width: 1920, height: 1080, fps: 60), expectedFps: 60);
    expect(find.text('1080p • 60 FPS'), findsOneWidget);
  });

  testWidgets('flags a frame rate that differs from the chosen FPS in red', (tester) async {
    await _pump(tester, const CameraSpecs(width: 1920, height: 1080, fps: 30), expectedFps: 60);
    final text = tester.widget<Text>(find.byType(Text));
    expect(text.data, '1080p • 30 FPS – 和設定的 60 FPS 不符');
    expect(text.style!.color, Colors.red);
  });

  testWidgets('does not compare when no FPS is expected (not the host)', (tester) async {
    await _pump(tester, const CameraSpecs(width: 1920, height: 1080, fps: 30));
    expect(find.text('1080p • 30 FPS'), findsOneWidget);
  });

  testWidgets('says so when the browser did not report a frame rate', (tester) async {
    await _pump(tester, const CameraSpecs(width: 1280, height: 720), expectedFps: 60);
    expect(find.text('720p • FPS 未回報'), findsOneWidget);
  });
}
