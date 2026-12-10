import 'package:flutter/material.dart';

import 'aya_design.dart';

/// The app theme built from the design tokens.
///
/// One palette only: green ground, cream text, gold accent. Screens that have
/// not been redesigned yet still pick up these colours, so the app never shows
/// two looks at once.
ThemeData buildAyaTheme() {
  final cream = Aya.mode == AyaMode.cream;
  final scheme = ColorScheme.fromSeed(
    seedColor: Aya.gold,
    brightness: cream ? Brightness.light : Brightness.dark,
    primary: Aya.gold,
    onPrimary: cream ? Aya.panelTop : Aya.ground,
    secondary: Aya.goldMid,
    onSecondary: cream ? Aya.panelTop : Aya.ground,
    surface: Aya.ground,
    onSurface: Aya.textPrimary,
    surfaceContainerLowest: Aya.ground,
    surfaceContainerHigh: Aya.panelBottom,
    surfaceContainerHighest: Aya.panelBottom,
    outline: Aya.hairline,
    outlineVariant: Aya.hairline,
  ).copyWith(
    error: Aya.danger,
    onError: Aya.textPrimary,
    onSurfaceVariant: Aya.textSecondary,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: cream ? Brightness.light : Brightness.dark,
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
          color: selected ? Aya.gold : Aya.textTertiary,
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
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Aya.ground
            : Aya.textTertiary,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Aya.gold
            : Aya.cardFill,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Aya.gold
            : Aya.hairline,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: Aya.gold,
      linearTrackColor: Aya.cardFill,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: Aya.gold,
      inactiveTrackColor: Aya.cardFill,
      thumbColor: Aya.goldLight,
      overlayColor: Color(0x22E3C08A),
    ),
    tabBarTheme: TabBarThemeData(
      indicatorColor: Aya.gold,
      labelColor: Aya.gold,
      unselectedLabelColor: Aya.textTertiary,
      labelStyle: Aya.kufi(12, weight: 600, color: Aya.gold),
      unselectedLabelStyle: Aya.kufi(12, weight: 500, color: Aya.textTertiary),
      dividerColor: Colors.transparent,
      overlayColor: WidgetStateProperty.all(Colors.transparent),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Aya.cardFill,
      selectedColor: Aya.gold.withValues(alpha: 0.07),
      labelStyle: Aya.sans(11, weight: 500, color: Aya.textSecondary),
      secondaryLabelStyle: Aya.sans(11, weight: 500, color: Aya.goldMid),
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
      backgroundColor: Aya.gold,
      foregroundColor: Aya.ground,
      elevation: 0,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: Aya.gold,
      selectionColor: Color(0x33E3C08A),
      selectionHandleColor: Aya.gold,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(Aya.gold.withValues(alpha: 0.25)),
      thickness: WidgetStateProperty.all(3),
    ),
  );
}
