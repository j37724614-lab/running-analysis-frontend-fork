import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/lens/lens_zoom.dart';

void main() {
  group('which back camera is which', () {
    test('the App is told the main and ultra-wide lenses by iOS', () {
      // iOS names a camera by an id that says nothing of the lens
      final lenses = BackLenses.pick(['0', '1', '2'], mainId: '1', ultraWideId: '2');
      expect(lenses.main, 1);
      expect(lenses.ultraWide, 2);
    });

    test('a browser names its lenses (Safari on an iPhone)', () {
      final lenses = BackLenses.pick([
        'Back Triple Camera',
        'Back Dual Wide Camera',
        'Back Ultra Wide Camera',
        'Back Camera',
        'Back Telephoto Camera',
      ]);
      expect(lenses.main, 3);
      expect(lenses.ultraWide, 2);
    });

    test('a telephoto lens listed first is neither the main lens nor the ultra-wide', () {
      final lenses = BackLenses.pick([
        'Back Telephoto Camera',
        'Back Camera',
        'Back Ultra Wide Camera',
      ]);
      expect(lenses.main, 1);
      expect(lenses.ultraWide, 2);
    });

    test('without a known ultra-wide there is no 0.5x, rather than a wrong lens', () {
      final lenses = BackLenses.pick(['0', '1']); // e.g. an Android phone, or an older App
      expect(lenses.main, 0);
      expect(lenses.ultraWide, isNull);
    });

    test('an iPhone without an ultra-wide has none, even with a telephoto lens', () {
      final lenses = BackLenses.pick(['id-wide', 'id-tele'], mainId: 'id-wide', ultraWideId: null);
      expect(lenses.main, 0);
      expect(lenses.ultraWide, isNull);
    });

    test('ids that are not in the list fall back to the names', () {
      final lenses = BackLenses.pick(['Back Camera', 'Back Ultra Wide Camera'], mainId: 'gone');
      expect(lenses.main, 0);
      expect(lenses.ultraWide, 1);
    });
  });

  group('the zoom numbers are the built-in Camera\'s', () {
    test('0.5x is the ultra-wide lens at its widest; 1x and up the main lens', () {
      expect(LensZoom.usesUltraWide(0.5, hasUltraWide: true), isTrue);
      expect(LensZoom.usesUltraWide(0.99, hasUltraWide: true), isTrue);
      expect(LensZoom.usesUltraWide(1.0, hasUltraWide: true), isFalse);
      expect(LensZoom.usesUltraWide(0.5, hasUltraWide: false), isFalse);
    });

    test('the ultra-wide covers 0.5x-1x by zooming itself 1x-2x', () {
      expect(LensZoom.hardwareZoom(0.5, onUltraWide: true), 1.0);
      expect(LensZoom.hardwareZoom(0.8, onUltraWide: true), closeTo(1.6, 1e-9));
      expect(LensZoom.hardwareZoom(1.0, onUltraWide: false), 1.0);
      expect(LensZoom.hardwareZoom(2.0, onUltraWide: false), 2.0);
    });

    test('the slider runs 0.5x-2x with an ultra-wide, 1x-2x without', () {
      expect(LensZoom.range(hasUltraWide: true, mainMax: 10), (min: 0.5, max: 2.0));
      expect(LensZoom.range(hasUltraWide: false, mainMax: 10), (min: 1.0, max: 2.0));
    });

    test('a main lens that cannot zoom keeps 1x', () {
      expect(LensZoom.range(hasUltraWide: false, mainMax: 1.0), (min: 1.0, max: 1.0));
      expect(LensZoom.range(hasUltraWide: true, mainMax: 1.0), (min: 0.5, max: 1.0));
    });

    test('the presets offered are the ones the phone can do', () {
      expect(LensZoom.presets(hasUltraWide: true, maxZoom: 2.0), [0.5, 1.0, 2.0]);
      expect(LensZoom.presets(hasUltraWide: false, maxZoom: 2.0), [1.0, 2.0]);
      expect(LensZoom.presets(hasUltraWide: true, maxZoom: 1.0), [0.5, 1.0]);
    });

    test('a preset reads as chosen at two decimals', () {
      expect(LensZoom.isPreset(0.5, 0.5), isTrue);
      expect(LensZoom.isPreset(1.004, 1.0), isTrue);
      expect(LensZoom.isPreset(1.2, 1.0), isFalse);
    });
  });
}
