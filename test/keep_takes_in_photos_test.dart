import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/photos_backup/keep_takes_in_photos.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test('every take goes to Photos only when the phone turned it on: off by default', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(keepTakesInPhotosProvider, (_, _) {});
    await _settle();
    expect(container.read(keepTakesInPhotosProvider), isFalse);
  });

  test('the choice is kept on the phone', () async {
    SharedPreferences.setMockInitialValues({});
    final first = ProviderContainer();
    first.listen(keepTakesInPhotosProvider, (_, _) {});
    await first.read(keepTakesInPhotosProvider.notifier).set(true);
    expect(first.read(keepTakesInPhotosProvider), isTrue);
    first.dispose();

    final again = ProviderContainer();
    addTearDown(again.dispose);
    again.listen(keepTakesInPhotosProvider, (_, _) {});
    await _settle();
    expect(again.read(keepTakesInPhotosProvider), isTrue);

    await again.read(keepTakesInPhotosProvider.notifier).set(false);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(KeepTakesInPhotosNotifier.prefKey), isFalse);
  });
}
