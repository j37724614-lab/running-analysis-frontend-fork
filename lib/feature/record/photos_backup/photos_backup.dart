/// A copy of a recording in the phone's Photos, for a take that may not be analysed or that would
/// otherwise be lost. The App only; the web saves nothing.
library;

export 'photos_backup_result.dart';
export 'photos_backup_stub.dart' if (dart.library.io) 'photos_backup_io.dart';
