import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/upload/widget/anchor_point_dialog.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/anchor_screens.dart' show kTestPicture;

const _corners = [
  {'x': 0.2, 'y': 0.3},
  {'x': 0.8, 'y': 0.3},
  {'x': 0.9, 'y': 0.7},
  {'x': 0.1, 'y': 0.7},
];

/// The notes about the automatic search for the sand pit follow the app's language.
void main() {
  for (final (locale, searching, found, notFound) in [
    (const Locale('en'), 'Looking for the sandpit', '4 pit corners were found', 'was not found'),
    (const Locale('zh'), '正在自動尋找沙坑', '已自動找到沙坑的 4 個角', '沒有自動找到沙坑'),
  ]) {
    for (final (corners, result) in [(_corners, found), (null, notFound)]) {
      testWidgets('$locale: "$searching", then "$result"', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final overrides = HttpOverrides.current;
        HttpOverrides.global = null; // the dialog asks a real server on this machine
        addTearDown(() => HttpOverrides.global = overrides);

        final answer = Completer<void>();
        final server = (await tester.runAsync(() => HttpServer.bind('127.0.0.1', 0)))!;
        addTearDown(() => server.close(force: true));
        server.listen((request) async {
          if (request.uri.path.endsWith('/pit_corners')) {
            await answer.future;
            request.response.headers.contentType = ContentType.json;
            request.response.write(jsonEncode({'points': corners}));
          } else {
            request.response.add(kTestPicture);
          }
          await request.response.close();
        });

        Future<void> until(Finder finder) async {
          for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
            await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
            await tester.pump(const Duration(milliseconds: 20));
          }
          expect(finder, findsOneWidget);
        }

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAnchorPointDialog(
                  context: context,
                  thumbnail: NetworkImage('http://127.0.0.1:${server.port}/temp_video/a/thumbnail'),
                  cameraIndex: 1,
                  suggestPitCorners: true,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.text('open'));
        await until(find.textContaining(searching));
        answer.complete();
        await until(find.textContaining(result));
        expect(find.textContaining(searching), findsNothing);
        if (locale.languageCode == 'en') {
          expect(find.textContaining(RegExp('[一-鿿]')), findsNothing);
        }
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 20)); // the kept-alive connections close
      });
    }
  }
}
