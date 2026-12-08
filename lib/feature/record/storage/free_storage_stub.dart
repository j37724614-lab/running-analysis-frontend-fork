/// The space left on this phone in bytes; null when it cannot be told.
///
/// A browser does not tell: its storage estimate is the quota it grants this site (a share of the
/// whole disk), which can be far more than is actually free, so it would only mislead.
Future<int?> readFreeStorageBytes() async => null;
