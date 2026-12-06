import 'package:shared_preferences/shared_preferences.dart';

enum PlayerBackground {
  standard('標準（黒×紫）'),
  artwork('アルバムアート'),
  pureBlack('ピュアブラック');

  const PlayerBackground(this.label);
  final String label;
}

class PlayerAppearance {
  const PlayerAppearance({
    this.glass = false,
    this.background = PlayerBackground.artwork,
    this.blur = 28,
    this.brightness = 1,
  });

  static const _key = 'player_appearance';
  static const legacyArtworkKey = 'artwork_background_enabled';
  static const maxBlur = 48.0;
  static const minBrightness = 0.5;
  static const maxBrightness = 1.5;

  final bool glass;
  final PlayerBackground background;
  final double blur;
  final double brightness;

  PlayerAppearance copyWith({
    bool? glass,
    PlayerBackground? background,
    double? blur,
    double? brightness,
  }) => PlayerAppearance(
    glass: glass ?? this.glass,
    background: background ?? this.background,
    blur: blur ?? this.blur,
    brightness: brightness ?? this.brightness,
  );

  static Future<PlayerAppearance> load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_key);
    final legacyBackground = (prefs.getBool(legacyArtworkKey) ?? true)
        ? PlayerBackground.artwork
        : PlayerBackground.standard;
    if (stored == null || stored.length != 4) {
      return PlayerAppearance(background: legacyBackground);
    }
    final background = PlayerBackground.values.asNameMap()[stored[1]];
    return PlayerAppearance(
      glass: stored[0] == 'true',
      background: background ?? legacyBackground,
      blur: _readDouble(stored[2], 28, 0, maxBlur),
      brightness: _readDouble(stored[3], 1, minBrightness, maxBrightness),
    );
  }

  static double _readDouble(
    String value,
    double fallback,
    double min,
    double max,
  ) {
    final parsed = double.tryParse(value);
    return parsed != null && parsed.isFinite
        ? parsed.clamp(min, max)
        : fallback;
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setStringList(_key, [
      glass.toString(),
      background.name,
      blur.toString(),
      brightness.toString(),
    ]);
    if (!saved) throw StateError('Could not save player appearance');
  }
}
