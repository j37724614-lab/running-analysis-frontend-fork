import 'package:flutter/material.dart';

/// The white card with a coloured border that the recording page's parts are on.
class RecordCard extends StatelessWidget {
  const RecordCard({super.key, this.padding = const EdgeInsets.all(24), required this.child});

  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(width: 3, color: Theme.of(context).primaryColor),
      ),
      child: child,
    );
  }
}
