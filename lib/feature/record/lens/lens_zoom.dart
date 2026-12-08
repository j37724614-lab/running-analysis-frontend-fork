import 'dart:math';

/// Which of the phone's back cameras is the main lens (1x) and which, if any, the ultra-wide
/// (0.5x), by index into the list the camera plugin gives.
class BackLenses {
  const BackLenses({required this.main, this.ultraWide});

  final int main;
  final int? ultraWide;

  // names a browser gives to lenses that are not the plain main lens
  static const _notMain = ['ultra', 'tele', 'dual', 'triple'];

  /// [mainId] and [ultraWideId] come from iOS itself (the plugin names an iOS camera by its id);
  /// without them (a browser, Android, an older App) the camera names are read. A lens that
  /// cannot be told for sure is no ultra-wide: then there is no 0.5x rather than a wrong lens.
  static BackLenses pick(List<String> names, {String? mainId, String? ultraWideId}) {
    final toldMain = mainId == null ? -1 : names.indexOf(mainId);
    if (toldMain >= 0) {
      final toldUltraWide = ultraWideId == null ? -1 : names.indexOf(ultraWideId);
      return BackLenses(main: toldMain, ultraWide: toldUltraWide >= 0 ? toldUltraWide : null);
    }
    final lower = [for (final name in names) name.toLowerCase()];
    final main = lower.indexWhere((name) => !_notMain.any(name.contains));
    final ultraWide = lower.indexWhere((name) => name.contains('ultra'));
    return BackLenses(main: max(main, 0), ultraWide: ultraWide >= 0 ? ultraWide : null);
  }
}

/// The zoom as the built-in Camera numbers it: 0.5x is the ultra-wide lens at its widest, 1x the
/// main lens, 2x the main lens zoomed in.
class LensZoom {
  static const double ultraWide = 0.5;
  static const double maxZoom = 2.0;

  static bool usesUltraWide(double zoom, {required bool hasUltraWide}) =>
      hasUltraWide && zoom < 1.0;

  /// The zoom to ask the lens in use for: the ultra-wide covers 0.5x-1x by zooming itself 1x-2x.
  static double hardwareZoom(double zoom, {required bool onUltraWide}) =>
      onUltraWide ? zoom / ultraWide : zoom;

  /// The slider's ends; [mainMax] is the most the main lens can zoom.
  static ({double min, double max}) range({required bool hasUltraWide, required double mainMax}) {
    return (min: hasUltraWide ? ultraWide : 1.0, max: min(maxZoom, mainMax));
  }

  static List<double> presets({required bool hasUltraWide, required double maxZoom}) => [
    if (hasUltraWide) ultraWide,
    1.0,
    if (maxZoom >= 2.0) 2.0,
  ];

  static bool isPreset(double zoom, double preset) =>
      zoom.toStringAsFixed(2) == preset.toStringAsFixed(2);
}
