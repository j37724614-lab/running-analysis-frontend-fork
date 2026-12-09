/// Where [PhotosBackup.save] left the copy.
enum PhotosBackupResult {
  /// The video is in Photos.
  inPhotos,

  /// Photos refused (no permission yet, or no space): the copy waits in the App's `pending_photos`
  /// folder (visible in the Files app) and goes to Photos on a later save or retry.
  pending,

  /// No copy was made.
  failed,
}
