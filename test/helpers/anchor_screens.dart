// ignore_for_file: depend_on_referenced_packages
import 'dart:convert';
import 'dart:io';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/auth/auth_state.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/widget/record_camera_view.dart';
import 'package:frontend/feature/upload/widget/anchor_point_dialog.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_camera.dart';

/// A small PNG in which every pixel has another colour.
final kTestPicture = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAABAAAAAJCAIAAAC0SDtlAAAAHUlEQVR42mNkYGBQZRAnHrEwuIszMJCARjXQRAMAew'
  'wRXkExTcEAAAAASUVORK5CYII=',
);

class _SignedIn extends AuthNotifier {
  @override
  AuthState build() => AuthState.authenticated('token', 'tester');
}

/// One of the two screens on which a user marks the anchors, driven by touches only.
abstract class AnchorScreen {
  AnchorScreen(this.tester);

  final WidgetTester tester;
  late AppLocalizations l10n;

  String get name;

  /// Opens the screen with the anchors set before, or none.
  Future<void> open({AnchorResult? anchors});

  /// Types the measured sizes (6.2, 3.1 and 5.2 m) and confirms; the anchors the app then has.
  Future<AnchorResult?> confirm();

  Future<void> _pumpApp(Widget home, {ProviderContainer? container}) async {
    l10n = await AppLocalizations.delegate.load(const Locale('zh'));
    final app = MaterialApp(
      locale: const Locale('zh'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: home),
    );
    await tester.pumpWidget(
      container == null
          ? ProviderScope(child: app)
          : UncontrolledProviderScope(container: container, child: app),
    );
  }

  /// The badge on these screens pulses forever, so pumpAndSettle would never return.
  Future<void> settle() async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Finder get _picture => find.byWidgetPredicate(
    (w) => w is GestureDetector && w.onPanStart != null && w.onTap != null,
  );

  /// Where the picture with the anchors is on the screen.
  Rect get picture => tester.getRect(_picture);

  /// On a small screen the upload dialog scrolls; the buttons are below the picture.
  Future<void> _scrollToPicture() async {
    await tester.ensureVisible(_picture);
    await tester.pump();
  }

  Offset at(double x, double y) => picture.topLeft + Offset(x * picture.width, y * picture.height);

  Future<void> tap(double x, double y) async {
    await _scrollToPicture();
    await tester.tapAt(at(x, y));
    await settle();
  }

  /// Drags with one finger. The screen hears of a drag only after the finger moved a little, so it
  /// touches down left of [from]; [midway] runs before the finger is lifted.
  Future<void> drag(Offset from, Offset to, {Future<void> Function()? midway}) async {
    await _scrollToPicture();
    final finger = await tester.startGesture(at(from.dx, from.dy) - const Offset(40, 0));
    await finger.moveTo(at(from.dx, from.dy));
    await finger.moveTo(at(to.dx, to.dy));
    await settle();
    await midway?.call();
    await finger.up();
    await settle();
  }

  /// The button of point [number] (1-6); only touch screens have these.
  Future<void> select(int number) async {
    final label = [l10n.point1, l10n.point2, l10n.point3, l10n.point4, l10n.point5, l10n.point6];
    final button = find.ancestor(of: find.text(label[number - 1]), matching: find.byType(InkWell));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await settle();
  }

  Future<void> press(String label) async {
    final button = find.text(label).last;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await settle();
  }

  /// The anchors as drawn; empty below two points, when no line is drawn.
  List<Offset> get points {
    final painters = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .where((painter) => '${painter.runtimeType}'.endsWith('QuadPainter'));
    if (painters.isEmpty) return const [];
    return List.of((painters.single as dynamic).points as List<Offset>);
  }
}

class UploadAnchorScreen extends AnchorScreen {
  UploadAnchorScreen(super.tester);

  AnchorResult? _confirmed;

  @override
  String get name => 'upload';

  @override
  Future<void> open({AnchorResult? anchors}) async {
    await _pumpApp(
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => _confirmed = await showAnchorPointDialog(
            context: context,
            thumbnail: MemoryImage(kTestPicture),
            cameraIndex: 0,
            initialAnchor: anchors,
          ),
          child: const Text('open'),
        ),
      ),
    );
    await press('open');
  }

  @override
  Future<AnchorResult?> confirm() async {
    for (final (i, metres) in ['6.2', '3.1', '5.2'].indexed) {
      await tester.enterText(find.byType(TextField).at(i), metres);
    }
    await settle();
    await press(l10n.confirmAnchor);
    return _confirmed;
  }
}

class RecordAnchorScreen extends AnchorScreen {
  RecordAnchorScreen(super.tester);

  late ProviderContainer container;

  @override
  String get name => 'record';

  @override
  Future<void> open({AnchorResult? anchors}) async {
    CameraPlatform.instance = FakeCamera(kTestPicture);
    _fakePlugins();
    container = ProviderContainer(overrides: [authProvider.overrideWith(_SignedIn.new)]);
    addTearDown(container.dispose);
    container.listen(recordControllerProvider, (_, _) {});
    if (anchors != null) container.read(recordControllerProvider.notifier).setAnchor(anchors);
    await _pumpApp(const RecordCameraView(), container: container);
    // opening the camera waits for real time, not for the test clock
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await settle();
    await tester.tap(find.byIcon(Icons.fullscreen));
    await settle();
    await enterAnchorMode();
  }

  /// Answers for the phone parts the recording page asks on opening: no sensors, one lens, and an
  /// empty folder for recordings that wait for upload.
  void _fakePlugins() {
    final folder = Directory.systemTemp.createTempSync('anchor_screens');
    addTearDown(() => folder.deleteSync(recursive: true));
    SharedPreferences.setMockInitialValues({});
    final answers = <String, Object? Function(MethodCall)>{
      'dev.fluttercommunity.plus/sensors/method': (_) => null,
      'dev.fluttercommunity.plus/sensors/accelerometer': (_) => null,
      'plugins.flutter.io/path_provider': (_) => folder.path,
      'running_analysis/camera_lenses': (_) => null,
    };
    answers.forEach((name, answer) {
      final channel = MethodChannel(name);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async => answer(call),
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
      );
    });
  }

  Future<void> enterAnchorMode() async {
    final isSet = container.read(recordControllerProvider).anchorIsSet;
    await press(isSet ? l10n.anchorSet : l10n.setAnchor);
  }

  @override
  Future<AnchorResult?> confirm() async {
    await press(l10n.confirmAnchor);
    for (final (i, metres) in ['6.2', '3.1', '5.2'].indexed) {
      await tester.enterText(find.byType(TextFormField).at(i), metres);
    }
    await press(l10n.applyAndSave);
    return container.read(recordControllerProvider).anchorResult;
  }
}
