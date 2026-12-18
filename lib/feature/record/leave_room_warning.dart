import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';

/// What leaving the room now would cost this phone, one line each, for the confirmation dialog.
List<String> leaveRoomWarnings(RecordState state) => [
  if (state.status == RecordStatus.recording &&
      !state.sittingOutTake &&
      state.myCameraIndex != null)
    '這台正在錄影：離開會中斷這一趟，這台的影片不會保留。',
  if (state.status == RecordStatus.uploading && state.role != RecordRole.monitor)
    '這一趟的影片還在處理或上傳：離開可能讓這一趟缺這台的影片。',
  if (state.anchorIsSet) '這台的錨點會清除，回來後要重新設定。',
];
