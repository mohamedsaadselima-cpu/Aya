import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import '../services/storage_service.dart';
import 'aya_design.dart';

/// What the reader chose for the palette.
///
/// [auto] follows the phone's own light/dark setting; [day] is the dew
/// palette; [night] is the deep green one. It is stored under
/// [ayaThemeModeKey], and the older values 'dark' and 'cream' still resolve.
enum AyaThemeChoice { auto, day, night }

AyaThemeChoice ayaThemeChoiceFromStorage(String? stored) {
  switch (stored) {
    case 'auto':
      return AyaThemeChoice.auto;
    case 'dew':
    case 'cream':
    case 'day':
      return AyaThemeChoice.day;
    default:
      return AyaThemeChoice.night;
  }
}

/// The palette a choice means right now. Only [AyaThemeChoice.auto] looks at
/// the phone; the other two are the reader's own instruction.
AyaMode resolveThemeChoice(AyaThemeChoice choice, Brightness platform) {
  switch (choice) {
    case AyaThemeChoice.auto:
      return platform == Brightness.dark ? AyaMode.dark : AyaMode.dew;
    case AyaThemeChoice.day:
      return AyaMode.dew;
    case AyaThemeChoice.night:
      return AyaMode.dark;
  }
}

/// Applies a choice to the whole app and stores it, so the next launch opens
/// in the same palette. The settings row, the home screen toggle and the long
/// press sheet all go through this one function.
Future<void> applyThemeChoice(
  StorageService storage,
  AyaThemeChoice choice, {
  Brightness? platform,
}) async {
  final brightness = platform ?? PlatformDispatcher.instance.platformBrightness;
  ayaMode.value = resolveThemeChoice(choice, brightness);
  await storage.setString(ayaThemeModeKey, ayaThemeChoiceToStorage(choice));
}

String ayaThemeChoiceToStorage(AyaThemeChoice choice) {
  switch (choice) {
    case AyaThemeChoice.auto:
      return 'auto';
    case AyaThemeChoice.day:
      return 'dew';
    case AyaThemeChoice.night:
      return 'dark';
  }
}

/// The label the sheets and the settings row show for a choice.
String ayaThemeChoiceLabel(AyaThemeChoice choice) {
  switch (choice) {
    case AyaThemeChoice.auto:
      return 'تلقائي حسب النظام';
    case AyaThemeChoice.day:
      return 'نهاري';
    case AyaThemeChoice.night:
      return 'ليلي';
  }
}
