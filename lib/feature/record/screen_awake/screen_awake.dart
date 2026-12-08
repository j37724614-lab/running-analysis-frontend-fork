export 'screen_awake_stub.dart'
    if (dart.library.js_interop) 'screen_awake_web.dart'
    if (dart.library.io) 'screen_awake_nonweb.dart';
