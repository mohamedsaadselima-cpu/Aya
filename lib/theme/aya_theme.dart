import 'package:flutter/material.dart';

import 'aya_design.dart';

/// The app theme built from the design tokens.
///
/// Two palettes, one shape: the night ground with gold as both action and
/// ornament, and the dew day palette where action is the deep green and gold
/// stays for the sacred and the ornamental. Screens that have not been
/// redesigned yet still pick up these colours, so the app never shows two
/// looks at once.
ThemeData buildAyaTheme() {
  final dew = Aya.mode == AyaMode.dew;
  final scheme = ColorScheme.fromSeed(
    seedColor: Aya.gold,
    brightness: dew ? Brightness.light : Brightness.dark,
    primary: Aya.primary,
    onPrimary: Aya.onPrimary,
    secondary: Aya.gold,
    onSecondary: Aya.onPrimary,
    surface: Aya.ground,
    onSurface: Aya.textPrimary,
    surfaceContainerLowest: Aya.ground,
    surfaceContainerHigh: Aya.panelBottom,
    surfaceContainerHighest: Aya.panelBottom,
    outline: Aya.hairline,
    outlineVariant: Aya.hairline,
  ).copyWith(
    error: Aya.danger,
    onError: Aya.onPrimary,
    onSurfaceVariant: Aya.textSecondary,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: dew ? Brightness.light : Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: Aya.ground,
    canvasColor: Aya.ground,
    cardColor: Aya.cardFill,
    dividerColor: Aya.hairline,
    splashFactory: InkRipple.splashFactory,
    fontFamily: Aya.sansFamily,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: Aya.sansFamily,
      bodyColor: Aya.textPrimary,
      displayColor: Aya.textPrimary,
    ).copyWith(
      titleLarge: Aya.kufi(20, weight: 700),
      titleMedium: Aya.kufi(16, weight: 600),
      titleSmall: Aya.kufi(14, weight: 500),
      bodyLarge: Aya.sans(14, weight: 400),
      bodyMedium: Aya.sans(13, weight: 400),
      bodySmall: Aya.sans(11, weight: 400, color: Aya.textSecondary),
      labelLarge: Aya.sans(12, weight: 500),
      labelMedium: Aya.sans(10.5, weight: 500, color: Aya.textSecondary),
      labelSmall: Aya.sans(9.5, weight: 500, color: Aya.textTertiary),
    ),
    appBarTheme: AppBarTheme(
      // An AppBar installs its own SystemUiOverlayStyle annotation. Left unset
      // it derives one from its background, and a transparent background gives
      // it nothing to read, so on the dew page the icons came out light. It is
      // set here from the same place the rest of the app reads.
      systemOverlayStyle: Aya.systemBars,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: Aya.textPrimary, size: 20),
      titleTextStyle: Aya.screenTitle,
    ),
    iconTheme: IconThemeData(color: Aya.textPrimary),
    dividerTheme: DividerThemeData(
      color: Aya.hairline,
      thickness: 1,
      space: 1,
    ),
    cardTheme: CardThemeData(
      color: Aya.cardFill,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Aya.radiusCard),
        side: BorderSide(color: Aya.hairline),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: Aya.gold,
      textColor: Aya.textPrimary,
      titleTextStyle: Aya.rowTitle,
      subtitleTextStyle: Aya.sans(10.5, weight: 400, color: Aya.textSecondary),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Aya.radiusRow),
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: Colors.transparent,
      selectedItemColor: Aya.gold,
      unselectedItemColor: Aya.textTertiary,
      selectedLabelStyle: TextStyle(fontSize: 10, fontFamily: Aya.kufiFamily),
      unselectedLabelStyle: TextStyle(
        fontSize: 10,
        fontFamily: Aya.kufiFamily,
      ),
      elevation: 0,
      type: BottomNavigationBarType.fixed,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.all(
        Aya.sans(10, weight: 500, color: Aya.textSecondary),
      ),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          // A selected state is the action colour. Gold is the sacred and
          // ornamental ink; it does not mean "chosen".
          color: selected ? Aya.primary : Aya.textTertiary,
        );
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Aya.cardFill,
      hintStyle: Aya.sans(12, weight: 400, color: Aya.textTertiary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Aya.radiusRow),
        borderSide: BorderSide(color: Aya.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Aya.radiusRow),
        borderSide: BorderSide(color: Aya.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Aya.radiusRow),
        borderSide: BorderSide(color: Aya.gold.withValues(alpha: 0.45)),
      ),
    ),
    // The same tokens AyaSwitch paints with, so a SwitchListTile that has not
    // been moved onto the shared widget yet still looks like it has: the off
    // state keeps a visible edge and a darker thumb, the on state is the
    // action colour with a light knob.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Aya.onPrimary
            : Aya.textTertiary,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Aya.primary
            : Aya.cardFill,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Aya.primary
            : Aya.textTertiary.withValues(alpha: 0.55),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: Aya.gold,
      linearTrackColor: Aya.cardFill,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: Aya.primary,
      inactiveTrackColor: Aya.cardFill,
      thumbColor: Aya.goldLight,
      overlayColor: Aya.sliderOverlay,
    ),
    tabBarTheme: TabBarThemeData(
      indicatorColor: Aya.primary,
      labelColor: Aya.primary,
      unselectedLabelColor: Aya.textTertiary,
      labelStyle: Aya.kufi(12, weight: 600, color: Aya.primary),
      unselectedLabelStyle: Aya.kufi(12, weight: 500, color: Aya.textTertiary),
      dividerColor: Colors.transparent,
      overlayColor: WidgetStateProperty.all(Colors.transparent),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Aya.cardFill,
      selectedColor: Aya.primary.withValues(alpha: 0.07),
      labelStyle: Aya.sans(11, weight: 500, color: Aya.textSecondary),
      secondaryLabelStyle: Aya.sans(11, weight: 500, color: Aya.primary),
      side: BorderSide(color: Aya.hairline),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Aya.radiusPill),
      ),
      showCheckmark: false,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Aya.panelBottom,
      contentTextStyle: Aya.sans(12, weight: 400, color: Aya.textPrimary),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Aya.radiusRow),
        side: BorderSide(color: Aya.hairline),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Aya.panelTop,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: Aya.panelTop,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        side: BorderSide(color: Aya.hairline, width: 1),
      ),
      showDragHandle: true,
      dragHandleColor: Aya.hairline,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Aya.panelTop,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: Aya.kufi(16, weight: 700),
      contentTextStyle: Aya.sans(13, weight: 400, color: Aya.textSecondary),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Aya.radiusCard),
        side: BorderSide(color: Aya.hairline),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Aya.panelTop,
      surfaceTintColor: Colors.transparent,
      textStyle: Aya.sans(12, weight: 400),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Aya.radiusRow),
        side: BorderSide(color: Aya.hairline),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: Aya.primary,
      foregroundColor: Aya.onPrimary,
      elevation: 0,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: Aya.primary,
      selectionColor: Aya.selection,
      selectionHandleColor: Aya.primary,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(Aya.gold.withValues(alpha: 0.25)),
      thickness: WidgetStateProperty.all(3),
    ),
  );
}
