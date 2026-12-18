import 'photos_backup_result.dart';

class PhotosBackup {
  Future<PhotosBackupResult> save(String videoPath, {String? name}) async =>
      PhotosBackupResult.failed;

  Future<PhotosBackupResult> keep(String videoPath, {String? name}) async =>
      PhotosBackupResult.failed;

  Future<int> retryPending() async => 0;
}

final photosBackup = PhotosBackup();
