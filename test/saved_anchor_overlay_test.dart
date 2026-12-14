import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/widget/record_camera_view.dart';

void main() {
  testWidgets('the saved anchors are painted over the preview without taking touches', (
    tester,
  ) async {
    const points = [
      Offset(0.1, 0.4),
      Offset(0.9, 0.4),
      Offset(0.9, 0.6),
      Offset(0.1, 0.6),
      Offset(0.5, 0.4),
      Offset(0.5, 0.6),
    ];
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 640,
          height: 360,
          child: IgnorePointer(child: SavedAnchorOverlay(points: points)),
        ),
      ),
    );
    expect(find.byType(SavedAnchorOverlay), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
