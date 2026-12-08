import 'package:flutter/material.dart';
import 'package:frontend/feature/record/device_name_store.dart';

/// Asks for this phone's name (e.g. "左側 i17"); null when cancelled.
class DeviceNameDialog extends StatefulWidget {
  const DeviceNameDialog({super.key, required this.initialName});

  final String initialName;

  static Future<String?> show(BuildContext context, {required String initialName}) =>
      showDialog<String>(
        context: context,
        builder: (_) => DeviceNameDialog(initialName: initialName),
      );

  @override
  State<DeviceNameDialog> createState() => _DeviceNameDialogState();
}

class _DeviceNameDialogState extends State<DeviceNameDialog> {
  late final TextEditingController _text = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_text.text);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('這台裝置的名稱'),
      content: TextField(
        controller: _text,
        autofocus: true,
        maxLength: DeviceNameStore.maxLength,
        decoration: const InputDecoration(hintText: '例如：左側 i17'),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('取消')),
        ElevatedButton(onPressed: _save, child: const Text('儲存')),
      ],
    );
  }
}
