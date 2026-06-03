import 'package:flutter/material.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const Map<String, int> _precomputedColors = {
    'assets/wallpaper/vinayak-sharma-vgv19wm8yQ4-unsplash.jpg': 4293500928,
    'assets/wallpaper/vimal-s-YcLiQSXzCiE-unsplash.jpg': 4287848184,
    'assets/wallpaper/wade-meng-LgCj9qcrfhI-unsplash.jpg': 4291647343,
    'assets/wallpaper/wil-stewart-2aCuwSh4RRk-unsplash.jpg': 4293096704,
    'assets/wallpaper/willian-justen-de-vasconcellos-_MMP5j_fCqw-unsplash.jpg': 4278229926,
    'assets/wallpaper/yuriy-kovalev-nN1HSDtKdlw-unsplash.jpg': 4286295755,
    'assets/wallpaper/tj-holowaychuk-iGrsa9rL11o-unsplash.jpg': 4293139075,
    'assets/wallpaper/tim-marshall-yEOCA6oiVqg-unsplash.jpg': 4283601854,
    'assets/wallpaper/shabeeba-ameen-Z_tkPpWxwZ4-unsplash.jpg': 4280316326,
    'assets/wallpaper/ryan-luca-4wvDmL_35wQ-unsplash.jpg': 4289216125,
    'assets/wallpaper/plufow-le-studio-ailrGVN0xNA-unsplash.jpg': 4285532834,
    'assets/wallpaper/paul-pastourmatzis-KT3WlrL_bsg-unsplash.jpg': 4280100404,
    'assets/wallpaper/oliver-guhr-uMY-Vx7jKOU-unsplash.jpg': 4282450097,
    'assets/wallpaper/oliver-guhr-nLjR95HKXmA-unsplash.jpg': 4294311948,
    'assets/wallpaper/nitish-meena-RbbdzZBKRDY-unsplash.jpg': 4291778048,
    'assets/wallpaper/ales-nesetril-Im7lZjxeLhg-unsplash.jpg': 4291828994,
    'assets/wallpaper/nikolai-lehmann-EYYrdXZxUAg-unsplash.jpg': 4289013796,
    'assets/wallpaper/nasa-5477L9Z5eqI-unsplash.jpg': 4279322765,
    'assets/wallpaper/mohammad-alizade-XgeZu2jBaVI-unsplash.jpg': 4278693576,
    'assets/wallpaper/milad-fakurian-nY14Fs8pxT8-unsplash.jpg': 4293527438,
    'assets/wallpaper/milo-galli-z3_RRiuZMBQ-unsplash.jpg': 4294265942,
    'assets/wallpaper/martin-martz-xjd0WUkltQo-unsplash.jpg': 4280035229,
    'assets/wallpaper/martin-martz-Rlb48BuaeWc-unsplash.jpg': 4280050664,
    'assets/wallpaper/martin-martz-D75NO7a9mjg-unsplash.jpg': 4278212290,
    'assets/wallpaper/martin-martz-3_x1FRGAEwY-unsplash.jpg': 4284023505,
    'assets/wallpaper/magicpattern-65O4Dw6-xLg-unsplash.jpg': 4280549618,
    'assets/wallpaper/kym-mackinnon-TUPrem65sUE-unsplash.jpg': 4285164396,
    'assets/wallpaper/kunal-patil-8ZKlgI_G-mw-unsplash.jpg': 4282174131,
    'assets/wallpaper/ken-cheung-KonWFWUaAuk-unsplash.jpg': 4284439998,
    'assets/wallpaper/jonatan-pie-3l3RwQdHRHg-unsplash.jpg': 4278360785,
    'assets/wallpaper/johannes-plenio-tNd8VXPjq0Q-unsplash.jpg': 4294194452,
    'assets/wallpaper/johannes-plenio-hvrpOmuMrAI-unsplash.jpg': 4291269927,
    'assets/wallpaper/jms-kFHz9Xh3PPU-unsplash.jpg': 4278750689,
    'assets/wallpaper/jeremy-bishop-dRltIJMupdc-unsplash.jpg': 4279944179,
    'assets/wallpaper/jeremy-bishop-G9i_plbfDgk-unsplash.jpg': 4278225830,
    'assets/wallpaper/ian-dooley-DuBNA1QMpPA-unsplash.jpg': 4278226590,
    'assets/wallpaper/hassaan-here-bKfkhVRAJTQ-unsplash.jpg': 4282573550,
    'assets/wallpaper/gradient-wallpapers-PFKx7Srejek-unsplash.jpg': 4280399341,
    'assets/wallpaper/eric-de-oliveira-6IG9S730yQo-unsplash.jpg': 4288970501,
    'assets/wallpaper/drew-beamer-kUHfMW8awpE-unsplash.jpg': 4293454056,
    'assets/wallpaper/dirk-lach-RYGq_PGtPPk-unsplash.jpg': 4282762495,
    'assets/wallpaper/codioful-formerly-gradienta-n2XqPm7Bqhk-unsplash.jpg': 4293656629,
    'assets/wallpaper/codioful-formerly-gradienta-bKESVqfxass-unsplash.jpg': 4278253792,
    'assets/wallpaper/codioful-formerly-gradienta-OzfD79w8ptA-unsplash.jpg': 4278190285,
    'assets/wallpaper/chris-saran-iXHHhfwJD1E-unsplash.jpg': 4293789968,
    'assets/wallpaper/chirayu-sharma-27heHQl2JtY-unsplash.jpg': 4282283425,
    'assets/wallpaper/cesar-couto-sKuVjm0xyLY-unsplash.jpg': 4292261246,
    'assets/wallpaper/buzz-andersen-E4944K_4SvI-unsplash.jpg': 4281435561,
    'assets/wallpaper/benjamin-voros-phIFdC6lA4E-unsplash.jpg': 4283138489,
    'assets/wallpaper/awishka-koshala-4rWuwY9HTi8-unsplash.jpg': 4294936104,
    'assets/wallpaper/asi-mong-2MaZTXk49zQ-unsplash.jpg': 4285474451,
    'assets/wallpaper/antonius-harel-iuZ38VM9-Uw-unsplash.jpg': 4287707848,
    'assets/wallpaper/antonius-harel-6zDsGT6ea1Y-unsplash.jpg': 4278234530,
    'assets/wallpaper/antonius-harel--s_TFrG8a7k-unsplash.jpg': 4288103995,
    'assets/wallpaper/anders-jilden-cYrMQA7a3Wc-unsplash.jpg': 4291247910,
    'assets/wallpaper/alexey-iskhakov-1yOybkxL2_w-unsplash.jpg': 4284397255,
    'assets/wallpaper/anders-jilden-GjwsHRIcQjU-unsplash.jpg': 4292231729,
  };

  static const Map<String, bool> _precomputedDark = {
    'assets/wallpaper/vinayak-sharma-vgv19wm8yQ4-unsplash.jpg': true,
    'assets/wallpaper/vimal-s-YcLiQSXzCiE-unsplash.jpg': true,
    'assets/wallpaper/wade-meng-LgCj9qcrfhI-unsplash.jpg': true,
    'assets/wallpaper/wil-stewart-2aCuwSh4RRk-unsplash.jpg': true,
    'assets/wallpaper/willian-justen-de-vasconcellos-_MMP5j_fCqw-unsplash.jpg': true,
    'assets/wallpaper/yuriy-kovalev-nN1HSDtKdlw-unsplash.jpg': false,
    'assets/wallpaper/tj-holowaychuk-iGrsa9rL11o-unsplash.jpg': true,
    'assets/wallpaper/tim-marshall-yEOCA6oiVqg-unsplash.jpg': true,
    'assets/wallpaper/shabeeba-ameen-Z_tkPpWxwZ4-unsplash.jpg': true,
    'assets/wallpaper/ryan-luca-4wvDmL_35wQ-unsplash.jpg': true,
    'assets/wallpaper/plufow-le-studio-ailrGVN0xNA-unsplash.jpg': true,
    'assets/wallpaper/paul-pastourmatzis-KT3WlrL_bsg-unsplash.jpg': true,
    'assets/wallpaper/oliver-guhr-uMY-Vx7jKOU-unsplash.jpg': true,
    'assets/wallpaper/oliver-guhr-nLjR95HKXmA-unsplash.jpg': true,
    'assets/wallpaper/nitish-meena-RbbdzZBKRDY-unsplash.jpg': true,
    'assets/wallpaper/ales-nesetril-Im7lZjxeLhg-unsplash.jpg': true,
    'assets/wallpaper/nikolai-lehmann-EYYrdXZxUAg-unsplash.jpg': true,
    'assets/wallpaper/nasa-5477L9Z5eqI-unsplash.jpg': true,
    'assets/wallpaper/mohammad-alizade-XgeZu2jBaVI-unsplash.jpg': true,
    'assets/wallpaper/milad-fakurian-nY14Fs8pxT8-unsplash.jpg': true,
    'assets/wallpaper/milo-galli-z3_RRiuZMBQ-unsplash.jpg': true,
    'assets/wallpaper/martin-martz-xjd0WUkltQo-unsplash.jpg': true,
    'assets/wallpaper/martin-martz-Rlb48BuaeWc-unsplash.jpg': true,
    'assets/wallpaper/martin-martz-D75NO7a9mjg-unsplash.jpg': true,
    'assets/wallpaper/martin-martz-3_x1FRGAEwY-unsplash.jpg': true,
    'assets/wallpaper/magicpattern-65O4Dw6-xLg-unsplash.jpg': true,
    'assets/wallpaper/kym-mackinnon-TUPrem65sUE-unsplash.jpg': true,
    'assets/wallpaper/kunal-patil-8ZKlgI_G-mw-unsplash.jpg': true,
    'assets/wallpaper/ken-cheung-KonWFWUaAuk-unsplash.jpg': true,
    'assets/wallpaper/jonatan-pie-3l3RwQdHRHg-unsplash.jpg': true,
    'assets/wallpaper/johannes-plenio-tNd8VXPjq0Q-unsplash.jpg': true,
    'assets/wallpaper/johannes-plenio-hvrpOmuMrAI-unsplash.jpg': true,
    'assets/wallpaper/jms-kFHz9Xh3PPU-unsplash.jpg': true,
    'assets/wallpaper/jeremy-bishop-dRltIJMupdc-unsplash.jpg': true,
    'assets/wallpaper/jeremy-bishop-G9i_plbfDgk-unsplash.jpg': true,
    'assets/wallpaper/ian-dooley-DuBNA1QMpPA-unsplash.jpg': true,
    'assets/wallpaper/hassaan-here-bKfkhVRAJTQ-unsplash.jpg': false,
    'assets/wallpaper/gradient-wallpapers-PFKx7Srejek-unsplash.jpg': true,
    'assets/wallpaper/eric-de-oliveira-6IG9S730yQo-unsplash.jpg': true,
    'assets/wallpaper/drew-beamer-kUHfMW8awpE-unsplash.jpg': false,
    'assets/wallpaper/dirk-lach-RYGq_PGtPPk-unsplash.jpg': true,
    'assets/wallpaper/codioful-formerly-gradienta-n2XqPm7Bqhk-unsplash.jpg': true,
    'assets/wallpaper/codioful-formerly-gradienta-bKESVqfxass-unsplash.jpg': true,
    'assets/wallpaper/codioful-formerly-gradienta-OzfD79w8ptA-unsplash.jpg': true,
    'assets/wallpaper/chris-saran-iXHHhfwJD1E-unsplash.jpg': true,
    'assets/wallpaper/chirayu-sharma-27heHQl2JtY-unsplash.jpg': true,
    'assets/wallpaper/cesar-couto-sKuVjm0xyLY-unsplash.jpg': true,
    'assets/wallpaper/buzz-andersen-E4944K_4SvI-unsplash.jpg': true,
    'assets/wallpaper/benjamin-voros-phIFdC6lA4E-unsplash.jpg': true,
    'assets/wallpaper/awishka-koshala-4rWuwY9HTi8-unsplash.jpg': true,
    'assets/wallpaper/asi-mong-2MaZTXk49zQ-unsplash.jpg': true,
    'assets/wallpaper/antonius-harel-iuZ38VM9-Uw-unsplash.jpg': true,
    'assets/wallpaper/antonius-harel-6zDsGT6ea1Y-unsplash.jpg': true,
    'assets/wallpaper/antonius-harel--s_TFrG8a7k-unsplash.jpg': true,
    'assets/wallpaper/anders-jilden-cYrMQA7a3Wc-unsplash.jpg': true,
    'assets/wallpaper/alexey-iskhakov-1yOybkxL2_w-unsplash.jpg': false,
    'assets/wallpaper/anders-jilden-GjwsHRIcQjU-unsplash.jpg': true,
  };

  // Default wallpaper
  String _wallpaperPath =
      'assets/wallpaper/magicpattern-65O4Dw6-xLg-unsplash.jpg';
  bool _isSolidColor = false;

  // Default colors (Winux Blue)
  Color _primaryColor = const Color(0xFF0078D4);
  bool _isDark = true;

  String get wallpaperPath => _wallpaperPath;
  bool get isSolidColor => _isSolidColor;
  Color get primaryColor => _primaryColor;
  bool get isDark => _isDark;

  ThemeProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _isSolidColor = prefs.getBool('theme_is_solid') ?? false;
    _wallpaperPath =
        prefs.getString('theme_wallpaper') ??
        'assets/wallpaper/magicpattern-65O4Dw6-xLg-unsplash.jpg';
    final primaryValue = prefs.getInt('theme_primary_color');
    if (primaryValue != null) _primaryColor = Color(primaryValue);
    _isDark = prefs.getBool('theme_is_dark') ?? true;
    notifyListeners();
  }

  Future<void> setWallpaper(String path) async {
    if (_wallpaperPath == path && !_isSolidColor) return;
    _wallpaperPath = path;
    _isSolidColor = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('theme_is_solid', false);
    await prefs.setString('theme_wallpaper', path);

    notifyListeners();
    await _extractColors(path);
  }

  Future<void> setSolidColor(Color color) async {
    _isSolidColor = true;
    _primaryColor = color;
    _isDark = color.computeLuminance() < 0.4;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('theme_is_solid', true);
    await prefs.setInt('theme_primary_color', color.toARGB32());
    await prefs.setBool('theme_is_dark', _isDark);

    notifyListeners();
  }

  Future<void> _extractColors(String path) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'color_cache_$path';
      final darkKey = 'dark_cache_$path';

      // Check static precomputed cache first (for new users without SharedPreferences cache)
      if (_precomputedColors.containsKey(path) && _precomputedDark.containsKey(path)) {
        _primaryColor = Color(_precomputedColors[path]!);
        _isDark = _precomputedDark[path]!;
        notifyListeners();
        return;
      }

      // Check SharedPreferences cache
      if (prefs.containsKey(cacheKey) && prefs.containsKey(darkKey)) {
        _primaryColor = Color(prefs.getInt(cacheKey)!);
        _isDark = prefs.getBool(darkKey)!;
        notifyListeners();
        return;
      }

      final palette = await PaletteGenerator.fromImageProvider(
        AssetImage(path),
        maximumColorCount: 20,
        size: const Size(200, 200), // Process a scaled-down version to prevent freezing
      );

      // Prefer vibrant/dominant color for primary
      Color? newPrimary = palette.dominantColor?.color;
      if (palette.vibrantColor != null) {
        newPrimary = palette.vibrantColor!.color;
      }

      if (newPrimary != null) {
        // Boost saturation slightly for better UI visibility
        final hsl = HSLColor.fromColor(newPrimary);
        _primaryColor =
            hsl
                .withSaturation((hsl.saturation * 1.2).clamp(0.0, 1.0))
                .toColor();
      }

      final luminance = palette.dominantColor?.color.computeLuminance() ?? 0.0;
      _isDark = luminance < 0.4;

      // Save to cache
      await prefs.setInt(cacheKey, _primaryColor.toARGB32());
      await prefs.setBool(darkKey, _isDark);

      // Also update current active settings
      await prefs.setInt('theme_primary_color', _primaryColor.toARGB32());
      await prefs.setBool('theme_is_dark', _isDark);

      notifyListeners();
    } catch (e) {
      debugPrint('Failed to extract colors from wallpaper: $e');
    }
  }

  /// Helper to get the current ThemeMode
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;
}
