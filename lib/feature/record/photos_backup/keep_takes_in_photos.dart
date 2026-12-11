import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 「每一趟都存一份到相簿」：this phone also puts every take it records into Photos, besides
/// uploading it. Off by default (each take is tens of MB); kept on the phone. The App only.
class KeepTakesInPhotosNotifier extends Notifier<bool> {
  static const String prefKey = 'record_keep_every_take_in_photos';

  @override
  bool build() {
    _load();
    return false;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(prefKey);
      if (saved != null && ref.mounted) state = saved;
    } catch (e) {
      if (kDebugMode) print('無法讀取「每一趟都存相簿」設定: $e');
    }
  }

  Future<void> set(bool keep) async {
    state = keep;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefKey, keep);
    } catch (e) {
      if (kDebugMode) print('無法記住「每一趟都存相簿」設定: $e');
    }
  }
}

final keepTakesInPhotosProvider = NotifierProvider<KeepTakesInPhotosNotifier, bool>(
  KeepTakesInPhotosNotifier.new,
);
