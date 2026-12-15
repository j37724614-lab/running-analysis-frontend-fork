import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/upload/widget/upload_all_view.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

/// The modes the upload page lets the user choose from; null when it shows no choice.
Future<SegmentedButton<AnalysisMode>?> _modeChoice(WidgetTester tester) async {
  tester.view.physicalSize = const Size(430, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [backendProvider.overrideWithValue(FakeBackendRepo())],
      child: const MaterialApp(
        locale: Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: UploadAllView())),
      ),
    ),
  );
  await tester.pump();
  final choice = find.byType(SegmentedButton<AnalysisMode>);
  return choice.evaluate().isEmpty ? null : tester.widget(choice);
}

void main() {
  testWidgets(
    'an iPhone offers Server, Local and Compare, starting on Server',
    (tester) async {
      final choice = await _modeChoice(tester);

      expect(choice?.segments.map((segment) => segment.value), [
        AnalysisMode.server,
        AnalysisMode.local,
        AnalysisMode.compare,
      ]);
      expect(choice?.selected, {AnalysisMode.server});
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'a device without the on-device engine offers no choice',
    (tester) async => expect(await _modeChoice(tester), isNull),
    variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.macOS}),
  );
}
