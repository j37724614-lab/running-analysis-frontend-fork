import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A phone, a tablet or a small window: points are placed with a finger, so each has a button.
bool isTouchLayout(BuildContext context) {
  final isMobilePlatform =
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
  return isMobilePlatform || MediaQuery.of(context).size.shortestSide < 600;
}
