import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// Answered by AppDelegate.swift.
const MethodChannel _channel = MethodChannel('running_analysis/camera_lenses');

/// iOS's own ids of the main and ultra-wide back cameras (the camera plugin names each camera by
/// this id); nulls elsewhere, or when an older App does not answer.
Future<({String? main, String? ultraWide})> readBackLensIds() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return (main: null, ultraWide: null);
  try {
    final ids = await _channel.invokeMapMethod<String, String?>('backLensIds');
    return (main: ids?['main'], ultraWide: ids?['ultraWide']);
  } catch (e) {
    if (kDebugMode) print('無法取得鏡頭種類: $e');
    return (main: null, ultraWide: null);
  }
}
