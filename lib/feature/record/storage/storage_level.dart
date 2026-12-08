import 'package:flutter/material.dart';

const int _mb = 1024 * 1024;
const int _gb = 1024 * _mb;

/// How short a recording phone is of space. A long-jump take at 1080p60 is roughly 50 MB, and a
/// video stays on the phone until it is uploaded.
enum StorageLevel {
  enough,
  // under 2 GB: clear some space soon
  low,
  // under 500 MB: a take may not fit
  critical;

  static const int lowBytes = 2 * _gb;
  static const int criticalBytes = 500 * _mb;

  static StorageLevel of(int freeBytes) {
    if (freeBytes < criticalBytes) return critical;
    if (freeBytes < lowBytes) return low;
    return enough;
  }
}

/// "3.3 GB", or "420 MB" under 1 GB.
String formatStorage(int bytes) =>
    bytes >= _gb ? '${(bytes / _gb).toStringAsFixed(1)} GB' : '${bytes ~/ _mb} MB';

/// The space a recording phone has left, in a device row.
class FreeStorageLine extends StatelessWidget {
  const FreeStorageLine({super.key, required this.freeBytes});

  final int freeBytes;

  @override
  Widget build(BuildContext context) {
    final level = StorageLevel.of(freeBytes);
    return Text(
      '剩餘空間 ${formatStorage(freeBytes)}',
      style: TextStyle(
        fontSize: 12,
        color: switch (level) {
          StorageLevel.enough => Colors.grey[700],
          StorageLevel.low => Colors.orange[800],
          StorageLevel.critical => Colors.red,
        },
        fontWeight: level == StorageLevel.enough ? null : FontWeight.bold,
      ),
    );
  }
}
