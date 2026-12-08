import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The room this phone was hosting, so that after the App closed or crashed the host goes back
/// to it. [deviceId] is the one the host had in the room: the server then replaces the host's old
/// entry instead of seeing a second host.
class LastHostRoom {
  const LastHostRoom({
    required this.roomId,
    required this.expectedCameraCount,
    required this.deviceId,
  });

  final String roomId;
  final int expectedCameraCount;
  final String deviceId;
}

/// Kept for an hour after the room was last seen; failing to read or write it only means the
/// host has to open the room again by hand.
class LastHostRoomStore {
  static const String _key = 'record_last_host_room';
  static const Duration maxAge = Duration(hours: 1);

  static Future<void> save(LastHostRoom room) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          'roomId': room.roomId,
          'expectedCameraCount': room.expectedCameraCount,
          'deviceId': room.deviceId,
          'savedAt': DateTime.now().toIso8601String(),
        }),
      );
    } catch (e) {
      if (kDebugMode) print('無法記住主控房間: $e');
    }
  }

  static Future<LastHostRoom?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final savedAt = DateTime.parse(json['savedAt'] as String);
      if (DateTime.now().difference(savedAt) > maxAge) return null;
      return LastHostRoom(
        roomId: json['roomId'] as String,
        expectedCameraCount: json['expectedCameraCount'] as int,
        deviceId: json['deviceId'] as String,
      );
    } catch (e) {
      if (kDebugMode) print('無法讀取上次的主控房間: $e');
      return null;
    }
  }

  static Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (e) {
      if (kDebugMode) print('無法清除上次的主控房間: $e');
    }
  }
}
