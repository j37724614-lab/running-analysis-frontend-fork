import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// Answered by AppDelegate.swift (iOS) and MainActivity.kt (Android).
const MethodChannel _channel = MethodChannel('running_analysis/screen_awake');

/// Keeps the screen from locking while [on]: a locked phone turns its camera off and drops out of
/// the room.
Future<void> setScreenAwake(bool on) async {
  if (defaultTargetPlatform != TargetPlatform.iOS &&
      defaultTargetPlatform != TargetPlatform.android) {
    return;
  }
  try {
    await _channel.invokeMethod<void>('setEnabled', {'enabled': on});
  } catch (e) {
    // not answered (an older App build) or failed: the phone locks as its settings say
    if (kDebugMode) print('無法設定螢幕常亮: $e');
  }
}
