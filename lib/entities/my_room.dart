/// An open recording room created by the logged-in account (GET /rooms/mine).
class MyRoom {
  final String roomId;
  final int expectedCameraCount;
  final int connectedDeviceCount;
  final List<int> occupiedCameraIndexes;
  final bool isRecording;

  const MyRoom({
    required this.roomId,
    required this.expectedCameraCount,
    required this.connectedDeviceCount,
    this.occupiedCameraIndexes = const [],
    this.isRecording = false,
  });

  factory MyRoom.fromJson(Map<String, dynamic> json) => MyRoom(
    roomId: json['roomId'] as String,
    expectedCameraCount: (json['expectedCameraCount'] as num?)?.toInt() ?? 1,
    connectedDeviceCount: (json['connectedDeviceCount'] as num?)?.toInt() ?? 0,
    occupiedCameraIndexes: [
      for (final index in (json['occupiedCameraIndexes'] as List? ?? const []))
        (index as num).toInt(),
    ],
    isRecording: json['recordingStatus'] == 'recording',
  );

  bool isTaken(int cameraIndex) => occupiedCameraIndexes.contains(cameraIndex);

  /// The first camera position nobody in the room uses yet; null when all are taken.
  int? get firstFreeCameraIndex {
    for (var i = 0; i < expectedCameraCount; i++) {
      if (!isTaken(i)) return i;
    }
    return null;
  }
}
