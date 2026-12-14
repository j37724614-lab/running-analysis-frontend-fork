import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:frontend/entities/takeoff_board_line.dart';

Future<TakeoffBoardLine?> selectManualTakeoffLine(BuildContext context, ui.Image image) async {
  final navigator = Navigator.of(context);
  final route = DialogRoute<TakeoffBoardLine>(
    context: context,
    builder: (_) => _ManualBoardDialog(image),
  );
  final result = navigator.push(route);
  unawaited(route.completed.whenComplete(image.dispose));
  return result;
}

class _ManualBoardDialog extends StatefulWidget {
  const _ManualBoardDialog(this.image);

  final ui.Image image;

  @override
  State<_ManualBoardDialog> createState() => _ManualBoardDialogState();
}

class _ManualBoardDialogState extends State<_ManualBoardDialog> {
  Offset? _first;

  void _addPoint(Offset position, Size size) {
    final point = Offset(position.dx / size.width, position.dy / size.height);
    if (_first case final first?) {
      // With a side-on camera the take-off edge needs two distinct image rows.
      if ((point.dy - first.dy).abs() * widget.image.height < 2) return;
      Navigator.of(context).pop(TakeoffBoardLine(first, point, isManual: true));
    } else {
      setState(() => _first = point);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(16),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_first == null ? '在踏板靠沙坑的邊，兩端各點一下' : '點同一條邊的另一端'),
          const SizedBox(height: 4),
          const Text('可用雙指放大與移動畫面'),
          const SizedBox(height: 8),
          Flexible(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final aspect = widget.image.width / widget.image.height;
                final width = math.min(constraints.maxWidth, constraints.maxHeight * aspect);
                final size = Size(width, width / aspect);
                return SizedBox.fromSize(
                  size: size,
                  child: InteractiveViewer(
                    maxScale: 10,
                    child: GestureDetector(
                      key: const ValueKey('manual-board-image'),
                      onTapUp: (details) => _addPoint(details.localPosition, size),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          RawImage(image: widget.image, fit: BoxFit.fill),
                          if (_first case final point?)
                            Positioned(
                              left: point.dx * size.width - 4,
                              top: point.dy * size.height - 4,
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFFFFD740),
                                ),
                                child: SizedBox(width: 8, height: 8),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (_first != null)
                TextButton(
                  onPressed: () => setState(() => _first = null),
                  child: const Text('重選第一點'),
                ),
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('取消')),
            ],
          ),
        ],
      ),
    ),
  );
}
