import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The progress screen shown while creating or joining a recording room.
class RoomConnectingView extends StatelessWidget {
  const RoomConnectingView({super.key, required this.roomId});

  /// Null while creating a room: its number is not known yet.
  final String? roomId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasRoomId = roomId != null && roomId!.isNotEmpty;
    final loadingText = hasRoomId
        ? '${l10n.statusProcessing}... (${l10n.roomNumber}: $roomId)'
        : '${l10n.statusProcessing}...';

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SpinKitCubeGrid(color: Theme.of(context).primaryColor, size: 50),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              loadingText,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
