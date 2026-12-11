import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/theme/theme_controller.dart';

/// The home screen toggle, the long press sheet and the settings row all go
/// through one controller, so these are the rules they all obey.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    storage = await StorageService.getInstance();
    ayaMode.value = AyaMode.dark;
  });

  tearDown(() => ayaMode.value = AyaMode.dark);

  group('stored choice', () {
    test('auto, day and night each resolve to themselves', () {
      expect(ayaThemeChoiceFromStorage('auto'), AyaThemeChoice.auto);
      expect(ayaThemeChoiceFromStorage('dew'), AyaThemeChoice.day);
      expect(ayaThemeChoiceFromStorage('dark'), AyaThemeChoice.night);
    });

    test('the old cream value still means the day palette', () {
      expect(ayaThemeChoiceFromStorage('cream'), AyaThemeChoice.day);
    });

    test('nothing stored, or an unknown value, is the night palette', () {
      expect(ayaThemeChoiceFromStorage(null), AyaThemeChoice.night);
      expect(ayaThemeChoiceFromStorage(''), AyaThemeChoice.night);
      expect(ayaThemeChoiceFromStorage('sepia'), AyaThemeChoice.night);
    });
  });

  group('what a choice means right now', () {
    test('auto follows the phone', () {
      expect(resolveThemeChoice(AyaThemeChoice.auto, Brightness.dark),
          AyaMode.dark);
      expect(resolveThemeChoice(AyaThemeChoice.auto, Brightness.light),
          AyaMode.dew);
    });

    test('day and night ignore the phone', () {
      expect(resolveThemeChoice(AyaThemeChoice.day, Brightness.dark),
          AyaMode.dew);
      expect(resolveThemeChoice(AyaThemeChoice.night, Brightness.light),
          AyaMode.dark);
    });
  });

  group('applying a choice', () {
    test('one tap toggles the palette and stores it', () async {
      await applyThemeChoice(storage, AyaThemeChoice.day);
      expect(Aya.mode, AyaMode.dew);
      expect(storage.getString(ayaThemeModeKey), 'dew');

      await applyThemeChoice(storage, AyaThemeChoice.night);
      expect(Aya.mode, AyaMode.dark);
      expect(storage.getString(ayaThemeModeKey), 'dark');
    });

    test('automatic stores auto and paints what the phone is on', () async {
      await applyThemeChoice(storage, AyaThemeChoice.auto,
          platform: Brightness.light);
      expect(storage.getString(ayaThemeModeKey), 'auto');
      expect(Aya.mode, AyaMode.dew);

      await applyThemeChoice(storage, AyaThemeChoice.auto,
          platform: Brightness.dark);
      expect(storage.getString(ayaThemeModeKey), 'auto');
      expect(Aya.mode, AyaMode.dark);
    });
  });
}
