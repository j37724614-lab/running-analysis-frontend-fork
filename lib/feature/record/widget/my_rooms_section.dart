import 'package:flutter/material.dart';
import 'package:frontend/entities/my_room.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The logged-in account's open rooms on the join card: tapping one fills in the room number and
/// a free camera position, so a phone on the same account joins without typing.
class MyRoomsSection extends StatefulWidget {
  const MyRoomsSection({
    super.key,
    required this.load,
    required this.onSelect,
    this.onMonitor,
    this.selectedRoomId,
  });

  final Future<List<MyRoom>> Function() load;
  final ValueChanged<MyRoom> onSelect;

  /// Joins the room as a monitor right away (also while it records); no button when null.
  final ValueChanged<MyRoom>? onMonitor;
  final String? selectedRoomId;

  @override
  State<MyRoomsSection> createState() => _MyRoomsSectionState();
}

class _MyRoomsSectionState extends State<MyRoomsSection> {
  late Future<List<MyRoom>> _rooms = widget.load();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(l10n.myActiveRooms, style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: l10n.searchMyRooms,
              onPressed: () => setState(() {
                _rooms = widget.load();
              }),
            ),
          ],
        ),
        FutureBuilder<List<MyRoom>>(
          future: _rooms,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(8),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final rooms = snapshot.data ?? const <MyRoom>[];
            if (rooms.isEmpty) {
              return Text(l10n.noActiveRoomsFound, style: TextStyle(color: Colors.grey[600]));
            }
            return Column(
              children: [
                for (final room in rooms)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.meeting_room),
                    title: Text('${l10n.roomNumber}: ${room.roomId}'),
                    subtitle: Text(
                      [
                        l10n.roomCamerasProgress(
                          room.occupiedCameraIndexes.length,
                          room.expectedCameraCount,
                        ),
                        if (room.isRecording) l10n.recordingInProgress,
                      ].join(' · '),
                    ),
                    selected: room.roomId == widget.selectedRoomId,
                    enabled: !room.isRecording,
                    onTap: () => widget.onSelect(room),
                    trailing: widget.onMonitor == null
                        ? null
                        : TextButton.icon(
                            icon: const Icon(Icons.grid_view_rounded, size: 16),
                            label: Text(l10n.joinRoomAsMonitorShort),
                            onPressed: () => widget.onMonitor!(room),
                          ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
