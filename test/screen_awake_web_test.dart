@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/screen_awake/screen_awake_web.dart';

void main() {
  test('the browser holds the screen on until told to let it lock', () async {
    await setScreenAwake(true);
    expect(debugScreenAwakeHeld, isTrue);
    await setScreenAwake(true); // asking again keeps the one lock
    expect(debugScreenAwakeHeld, isTrue);

    await setScreenAwake(false);
    expect(debugScreenAwakeHeld, isFalse);
  });
}
