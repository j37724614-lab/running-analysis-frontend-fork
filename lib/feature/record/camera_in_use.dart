import 'package:frontend/feature/record/record_enums.dart';

/// Whether closing and opening the camera now would end a take: while it records (also in the
/// moment between the room's stop and the scheduled stop time) and until its video is taken.
bool isCameraInUse({required RecordStatus status, required bool isRecordingVideo}) =>
    isRecordingVideo || status == RecordStatus.recording || status == RecordStatus.uploading;
