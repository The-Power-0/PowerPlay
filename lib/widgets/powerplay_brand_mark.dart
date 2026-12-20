import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';
import '../theme/powerplay_palette_release_adapter.dart';

const christmasBrandAsset = 'assets/brand/seasonal/christmas.png';

/// One artwork resolver for every branded Flutter surface. A future seasonal
/// palette can add an asset here without changing the screen widgets.
String powerPlayBrandAsset(PowerPlayPalette? palette, String standardAsset) =>
    palette == PowerPlayPalette.christmas ? christmasBrandAsset : standardAsset;

class PowerPlayBrandMark extends StatelessWidget {
  const PowerPlayBrandMark({super.key, required this.standardAsset, required this.size});

  final String standardAsset;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    powerPlayBrandAsset(context.watch<ThemeProvider?>()?.curatedPalette, standardAsset),
    width: size,
    height: size,
    fit: BoxFit.contain,
  );
}

@immutable
class ChristmasBrandTheme extends ThemeExtension<ChristmasBrandTheme> {
  const ChristmasBrandTheme();

  @override
  ChristmasBrandTheme copyWith() => this;

  @override
  ChristmasBrandTheme lerp(covariant ChristmasBrandTheme? other, double t) => this;
}

ThemeData withSeasonalBrand(ThemeData theme, PowerPlayPalette palette) =>
    palette == PowerPlayPalette.christmas
        ? theme.copyWith(extensions: [...theme.extensions.values, const ChristmasBrandTheme()])
        : theme;
