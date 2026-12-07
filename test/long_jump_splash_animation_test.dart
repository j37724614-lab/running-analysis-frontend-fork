import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/splash/long_jump_splash_animation.dart';

void main() {
  test('the takeoff foot stays on the board while the jumper takes off', () {
    for (final t in [LongJumpScene.takeoffStart, 1.08, LongJumpScene.takeoffEnd - 0.001]) {
      final ankle = LongJumpScene.frameAt(t).legA.last;
      expect(ankle.dx, closeTo(LongJumpScene.boardX, 1e-9), reason: 't=$t');
      expect(ankle.dy, closeTo(LongJumpScene.ground, 1e-9), reason: 't=$t');
    }
  });

  test('the flight arcs above the board and comes down heel first at the landing spot', () {
    final takeoff = LongJumpScene.frameAt(LongJumpScene.takeoffEnd).hip;
    final midAir = LongJumpScene.frameAt((LongJumpScene.takeoffEnd + LongJumpScene.landing) / 2).hip;
    final touchdown = LongJumpScene.frameAt(LongJumpScene.landing).legA.last;

    expect(midAir.dy, lessThan(takeoff.dy - 15));
    expect(touchdown.dx, closeTo(LongJumpScene.landX, 1e-9));
    expect(touchdown.dy, closeTo(LongJumpScene.ground, 1e-9));
  });

  test('after landing the heel stays in the sand while the jumper sits down', () {
    for (var t = LongJumpScene.landing; t < LongJumpScene.loopEnd; t += 0.05) {
      final frame = LongJumpScene.frameAt(t);
      expect(frame.legA.last.dy, closeTo(LongJumpScene.ground, 1e-9), reason: 't=$t');
      expect(frame.legA.last.dx, inInclusiveRange(LongJumpScene.landX, LongJumpScene.landX + 3));
      // Seated with bent knees: the knee is above the hip, the hip is just above the sand.
      if (t >= LongJumpScene.seated) {
        expect(frame.legA[1].dy, lessThan(frame.hip.dy), reason: 't=$t');
        expect(LongJumpScene.ground - frame.hip.dy, inInclusiveRange(0, 5), reason: 't=$t');
      }
    }
  });

  test('the jumper fades in at the start of the loop and out at its end', () {
    expect(LongJumpScene.frameAt(LongJumpScene.loopStart).runnerOpacity, 0);
    expect(LongJumpScene.frameAt(1.4).runnerOpacity, 1);
    expect(LongJumpScene.frameAt(LongJumpScene.loopEnd - 0.01).runnerOpacity, 0);
  });

  testWidgets('the animation plays through whole loops without errors', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Center(child: LongJumpSplashAnimation()))),
    );
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(LongJumpSplashAnimation), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with animations turned off it shows a still frame', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: Scaffold(body: Center(child: LongJumpSplashAnimation()))),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.transientCallbackCount, 0, reason: 'no ticker keeps the animation running');
  });
}
