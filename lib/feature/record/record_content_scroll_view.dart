import 'package:flutter/material.dart';

/// Scrolls the entry cards or the room, centred when there is room to spare.
///
/// The page puts both in the same one, so that leaving a room keeps the scroll position.
class RecordContentScrollView extends StatelessWidget {
  const RecordContentScrollView({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: child),
        ),
      ),
    );
  }
}
