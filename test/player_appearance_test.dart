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
