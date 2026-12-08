import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

bool _wanted = false;
web.WakeLockSentinel? _lock;
bool _watchingVisibility = false;

/// Keeps the screen from locking while [on] (Screen Wake Lock: Safari 16.4+, Chrome). The browser
/// drops the lock whenever the tab is hidden, so it is asked for again when the tab is back.
Future<void> setScreenAwake(bool on) async {
  _wanted = on;
  if (!_watchingVisibility) {
    _watchingVisibility = true;
    web.document.addEventListener(
      'visibilitychange',
      ((web.Event _) {
        if (_wanted && web.document.visibilityState == 'visible') _request();
      }).toJS,
    );
  }
  if (on) {
    await _request();
  } else {
    final lock = _lock;
    _lock = null;
    try {
      await lock?.release().toDart;
    } catch (_) {}
  }
}

/// Whether the browser is holding the screen on right now.
@visibleForTesting
bool get debugScreenAwakeHeld => _lock != null && !_lock!.released;

Future<void> _request() async {
  if (_lock != null && !_lock!.released) return;
  try {
    final lock = await web.window.navigator.wakeLock.request('screen').toDart;
    if (_wanted) {
      _lock = lock;
    } else {
      await lock.release().toDart; // turned off while asking
    }
  } catch (e) {
    // no Wake Lock in this browser, or refused (e.g. hidden tab): the screen locks as set
    if (kDebugMode) print('無法讓螢幕保持常亮: $e');
  }
}
