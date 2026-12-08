export 'camera_snapshot_stub.dart'
    if (dart.library.js_interop) 'camera_snapshot_web.dart'
    if (dart.library.io) 'camera_snapshot_nonweb.dart';
