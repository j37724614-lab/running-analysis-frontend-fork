import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/feature/guide/guide_steps_factory.dart';
import 'package:frontend/feature/record/record_card.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/room_entry/room_entry_choices.dart';
import 'package:frontend/feature/record/widget/my_rooms_section.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The cards for creating a room or joining one as another camera.
class RoomEntryView extends StatelessWidget {
  const RoomEntryView({super.key, required this.choices});

  final RoomEntryChoices choices;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          spacing: 24,
          children: [
            _CreateRoomCard(choices: choices),
            Text(context.l10n.orDivider, style: const TextStyle(fontWeight: FontWeight.bold)),
            _JoinRoomCard(choices: choices),
          ],
        ),
      ),
    );
  }
}

class _CreateRoomCard extends ConsumerStatefulWidget {
  const _CreateRoomCard({required this.choices});

  final RoomEntryChoices choices;

  @override
  ConsumerState<_CreateRoomCard> createState() => _CreateRoomCardState();
}

class _CreateRoomCardState extends ConsumerState<_CreateRoomCard> {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final choices = widget.choices;
    return RecordCard(
      key: GuideKeys.recordRoleMasterKey,
      child: Column(
        spacing: 12,
        children: [
          Icon(Icons.stars, size: 48, color: Theme.of(context).primaryColorDark),
          Text(
            l10n.masterDevice,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(l10n.masterDeviceDescription, textAlign: TextAlign.center),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(l10n.expectedDeviceCount),
              DropdownButton2<int>(
                value: choices.expectedDeviceCount,
                items: cameraCountChoices
                    .map((count) => DropdownMenuItem(value: count, child: Text(count.toString())))
                    .toList(),
                onChanged: (value) => setState(() => choices.expectedDeviceCount = value!),
                iconStyleData: const IconStyleData(
                  icon: Icon(Icons.arrow_forward_ios_outlined),
                  iconSize: 12,
                ),
                dropdownStyleData: DropdownStyleData(
                  maxHeight: 200,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
                  scrollbarTheme: const ScrollbarThemeData(radius: Radius.circular(40)),
                ),
              ),
            ],
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.black,
              minimumSize: const Size(double.infinity, 48),
            ),
            onPressed: () {
              choices.roomNumber.clear();
              ref.read(recordControllerProvider.notifier).createRoom(choices.expectedDeviceCount);
            },
            child: Text(
              l10n.createRecordingRoom,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _JoinRoomCard extends ConsumerStatefulWidget {
  const _JoinRoomCard({required this.choices});

  final RoomEntryChoices choices;

  @override
  ConsumerState<_JoinRoomCard> createState() => _JoinRoomCardState();
}

class _JoinRoomCardState extends ConsumerState<_JoinRoomCard> {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final choices = widget.choices;
    return RecordCard(
      key: GuideKeys.recordRoleSlaveKey,
      child: Column(
        spacing: 12,
        children: [
          Icon(Icons.phonelink, size: 48, color: Theme.of(context).primaryColorDark),
          Text(l10n.slaveDevice, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          MyRoomsSection(
            load: () => ref.read(backendProvider).getMyRooms(),
            onMonitor: (room) {
              choices.roomNumber.text = room.roomId;
              ref.read(recordControllerProvider.notifier).joinRoomAsMonitor(room.roomId);
            },
            selectedRoomId: choices.pickedRoom?.roomId,
            onSelect: (room) => setState(() {
              choices.pickedRoom = room;
              choices.roomNumber.text = room.roomId;
              choices.cameraIndex = room.firstFreeCameraIndex ?? 0;
            }),
          ),
          TextField(
            controller: choices.roomNumber,
            keyboardType: TextInputType.number, // room numbers are 6 digits
            onChanged: (_) {
              if (choices.pickedRoom != null) setState(() => choices.pickedRoom = null);
            },
            decoration: InputDecoration(
              hintText: l10n.enterRoomNumber,
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.meeting_room),
            ),
          ),
          DropdownButtonFormField<int>(
            value: choices.cameraIndex,
            decoration: InputDecoration(
              labelText: l10n.selectCameraPosition,
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.camera_alt),
            ),
            items: List.generate(
              choices.pickedRoom?.expectedCameraCount ?? maxCameraCount,
              (index) => DropdownMenuItem(
                value: index,
                child: Text(
                  choices.pickedRoom?.isTaken(index) == true
                      ? '${l10n.camera} ${index + 1}（${l10n.cameraOccupied}）'
                      : '${l10n.camera} ${index + 1}',
                ),
              ),
            ),
            onChanged: (value) => setState(() => choices.cameraIndex = value!),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.black,
              backgroundColor: Theme.of(context).primaryColor,
              minimumSize: const Size(double.infinity, 48),
            ),
            onPressed: () {
              if (choices.roomNumber.text.isNotEmpty) {
                ref
                    .read(recordControllerProvider.notifier)
                    .joinRoom(choices.roomNumber.text, choices.cameraIndex);
              }
            },
            child: Text(
              l10n.joinRecordingRoom,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.teal[900],
              minimumSize: const Size(double.infinity, 44),
            ),
            icon: const Icon(Icons.grid_view_rounded),
            onPressed: () {
              if (choices.roomNumber.text.isNotEmpty) {
                ref
                    .read(recordControllerProvider.notifier)
                    .joinRoomAsMonitor(choices.roomNumber.text);
              }
            },
            label: Text(l10n.joinAsMonitor),
          ),
          Text(
            l10n.joinAsMonitorDescription,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }
}
