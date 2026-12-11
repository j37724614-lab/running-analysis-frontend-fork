// Host side of the on-iPhone tests in integration_test/. `flutter test` cannot reach a phone over
// Wi-Fi (it never publishes the VM service port), so run them through `flutter drive`:
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/iphone_device_test.dart -d <iPhone id>
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver();
