import 'powerplay_palette.dart';

/// Annual holidays in priority order. Add future seasons here without
/// introducing another setting or changing the user's saved palette.
class SeasonalPalette {
  const SeasonalPalette(this.palette, this.isActive);

  final PowerPlayPalette palette;
  final bool Function(DateTime localDate) isActive;

  static final List<SeasonalPalette> seasons = [
    SeasonalPalette(PowerPlayPalette.christmas, (date) => date.month == DateTime.december),
  ];

  static PowerPlayPalette? activeOn(DateTime localDate) {
    for (final season in seasons) {
      if (season.isActive(localDate)) return season.palette;
    }
    return null;
  }

  static PowerPlayPalette resolve(PowerPlayPalette saved, {required bool enabled, required DateTime localDate}) =>
      (enabled ? activeOn(localDate) : null) ?? saved;
}
