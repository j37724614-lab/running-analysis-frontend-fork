import 'package:flutter/material.dart';
import 'package:frontend/entities/my_room.dart';

/// The page-owned values entered on the create and join cards.
///
/// They survive connecting, entering a room, and leaving it again.
class RoomEntryChoices {
  RoomEntryChoices({required this.cameraIndex});

  final TextEditingController roomNumber = TextEditingController();

  // picked from the account's open rooms; forgotten once the number is edited
  MyRoom? pickedRoom;
  int cameraIndex;
  int expectedDeviceCount = 1;

  void dispose() {
    roomNumber.dispose();
  }
}
