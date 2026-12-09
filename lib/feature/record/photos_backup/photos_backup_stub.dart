import 'photos_backup_result.dart';

class PhotosBackup {
  Future<PhotosBackupResult> save(String videoPath) async => PhotosBackupResult.failed;

  Future<int> retryPending() async => 0;
}

final photosBackup = PhotosBackup();
