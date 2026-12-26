// One part of a video on its way to the server, through the App's real network code.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/rest_backend_repo.dart';
import 'package:frontend/utils/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Connects every request, whatever its address, to the test's own server.
class _ToTestServer extends HttpOverrides {
  _ToTestServer(this.port);

  final int port;

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (_, _, _) => Socket.startConnect(InternetAddress.loopbackIPv4, port);
}

void main() {
  test('tells of its progress, and stops when cancelled', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'auth_token': 'token'});
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final arrived = Completer<HttpRequest>();
    server.listen((request) {
      // takes everything and never answers
      request.listen(null, onError: (_) {});
      arrived.complete(request);
    });

    await HttpOverrides.runWithHttpOverrides(() async {
      final cancelled = Completer<void>();
      var progress = 0;
      final upload = RestBackendRepo().uploadVideoPart(
        'abc',
        3,
        Uint8List(300000),
        onProgress: () => progress++,
        cancelled: cancelled.future,
      );
      unawaited(upload.catchError((_) {}));
      final request = await arrived.future;
      expect(request.uri.path, Uri.parse(API.uploadVideoPart('abc', 3)).path);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(progress, greaterThan(0));
      cancelled.complete();
      await expectLater(
        upload.timeout(const Duration(seconds: 2)),
        throwsA(isNot(isA<TimeoutException>())),
      );
    }, _ToTestServer(server.port));
  });
}
