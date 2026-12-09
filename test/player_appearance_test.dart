import 'package:flutter/material.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/player_appearance.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'fresh installs retain the existing artwork background and solid UI',
    () async {
      SharedPreferences.setMockInitialValues({});
      final appearance = await PlayerAppearance.load();
      expect(appearance.background, PlayerBackground.artwork);
      expect(appearance.glass, isFalse);
      expect(appearance.blur, 28);
      expect(appearance.brightness, 1);
    },
  );

  test('unsaved accent uses the original violet', () async {
    SharedPreferences.setMockInitialValues({});
    final appearance = await PlayerAppearance.load();
    expect(appearance.accent, PlayerAccentColor.violet);
    expect(appearance.accent.color, const Color(0xFF8A3FFC));
  });

  test(
    'four-field appearance preserves all settings with default violet',
    () async {
      SharedPreferences.setMockInitialValues({
        'player_appearance': ['true', 'pureBlack', '18', '0.8'],
      });
      final appearance = await PlayerAppearance.load();
      expect(appearance.glass, isTrue);
      expect(appearance.background, PlayerBackground.pureBlack);
      expect(appearance.blur, 18);
      expect(appearance.brightness, 0.8);
      expect(appearance.accent, PlayerAccentColor.violet);
    },
  );

  test('accent is saved by identifier and restored on reload', () async {
    SharedPreferences.setMockInitialValues({});
    await const PlayerAppearance(accent: PlayerAccentColor.cyan).save();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('player_appearance')?.last, 'cyan');
    SharedPreferences.resetStatic();
    final appearance = await PlayerAppearance.load();
    expect(appearance.accent, PlayerAccentColor.cyan);
    expect(appearance.copyWith(glass: true).accent, PlayerAccentColor.cyan);
  });

  test('legacy disabled artwork maps to the standard background', () async {
    SharedPreferences.setMockInitialValues({
      PlayerAppearance.legacyArtworkKey: false,
    });
    final appearance = await PlayerAppearance.load();
    expect(appearance.background, PlayerBackground.standard);
    expect(appearance.glass, isFalse);
  });

  test(
    'reload restores glass, background and artwork controls independently',
    () async {
      SharedPreferences.setMockInitialValues({
        PlayerAppearance.legacyArtworkKey: true,
      });
      const appearance = PlayerAppearance(
        glass: true,
        background: PlayerBackground.pureBlack,
        blur: 18,
        brightness: 0.8,
      );
      await appearance.save();
      SharedPreferences.resetStatic();
      var restored = await PlayerAppearance.load();
      expect(restored.glass, isTrue);
      expect(restored.background, PlayerBackground.pureBlack);
      expect(restored.blur, 18);
      expect(restored.brightness, 0.8);

      await restored.copyWith(background: PlayerBackground.artwork).save();
      SharedPreferences.resetStatic();
      restored = await PlayerAppearance.load();
      expect(restored.glass, isTrue);
      expect(restored.background, PlayerBackground.artwork);
      expect(restored.blur, 18);
      expect(restored.brightness, 0.8);
    },
  );
}
