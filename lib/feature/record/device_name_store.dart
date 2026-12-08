import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The name this phone was given (e.g. "左側 i17"), so the host can tell the phones in a room apart.
/// Kept on the phone; failing to read or write it only means the phone shows up without a name.
class DeviceNameStore {
  static const String _key = 'record_device_name';
  static const int maxLength = 20;

  static Future<String> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_key) ?? '';
    } catch (e) {
      if (kDebugMode) print('無法讀取裝置名稱: $e');
      return '';
    }
  }

  static Future<void> save(String name) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, name);
    } catch (e) {
      if (kDebugMode) print('無法記住裝置名稱: $e');
    }
  }
}
