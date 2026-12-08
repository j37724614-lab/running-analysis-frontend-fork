import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// Answered by AppDelegate.swift (iOS) and MainActivity.kt (Android).
const MethodChannel _channel = MethodChannel('running_analysis/storage_space');

/// The space left on this phone in bytes; null when it cannot be told.
Future<int?> readFreeStorageBytes() async {
  if (defaultTargetPlatform != TargetPlatform.iOS &&
      defaultTargetPlatform != TargetPlatform.android) {
    return null;
  }
  try {
    return await _channel.invokeMethod<int>('getFreeBytes');
  } catch (e) {
    // not answered (an older App build) or failed: unknown, which warns about nothing
    if (kDebugMode) print('無法讀取剩餘空間: $e');
    return null;
  }
}
