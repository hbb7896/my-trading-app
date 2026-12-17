import 'package:flutter/material.dart';

/// Shared design tokens for Trend Lab and Trading Master.
///
/// A single low-saturation ink-graphite ramp with one muted seafoam-mint
/// accent that echoes the TM monogram. Rich color is reserved for charts
/// and signed figures.

// Neutral ramp (deepest → raised).
const bgDeepest = Color(0xff0d1014);
const bgCanvas = Color(0xff111419);
const bgSurface = Color(0xff161a21);
const bgRaised = Color(0xff1d222b);

// Hairlines derived from primary text.
const borderHairline = Color(0x14eef1f6);
const borderStrong = Color(0x24eef1f6);

// Text.
const textPrimary = Color(0xffedf0f5);
const textSecondary = Color(0xffa0a8b6);
const textMuted = Color(0xff8690a0);

// Accent and semantics.
const accentMint = Color(0xff68d4a7);
const semanticPos = Color(0xff52c493);
const semanticNeg = Color(0xffe26d78);
const semanticWarn = Color(0xffd6b66f);

// Typography.
const appFontFamily = 'DMSans';
const appFontFallback = <String>['NotoSansKR'];
const appTabular = <FontFeature>[FontFeature.tabularFigures()];

// Spacing (4px grid).
const s4 = 4.0,
    s8 = 8.0,
    s12 = 12.0,
    s16 = 16.0,
    s20 = 20.0,
    s24 = 24.0,
    s32 = 32.0,
    s40 = 40.0,
    s48 = 48.0;

// Radii (nested-radius safe).
const rSm = 4.0, rChip = 6.0, rControl = 8.0, rCard = 12.0, rDialog = 16.0;

/// Tabular numeric text style.
TextStyle numStyle({
  double size = 13,
  Color color = textPrimary,
  FontWeight weight = FontWeight.w400,
  double? height,
}) => TextStyle(
  fontSize: size,
  color: color,
  fontWeight: weight,
  height: height,
  fontFeatures: appTabular,
);

/// Signed color for profit/loss figures. Zero stays quiet.
Color signedColor(num n) => n > 0
    ? semanticPos
    : n < 0
    ? semanticNeg
    : textMuted;

ThemeData buildAppTheme() {
  const scheme = ColorScheme.dark(
    primary: textPrimary,
    onPrimary: bgCanvas,
    secondary: accentMint,
    onSecondary: Color(0xff091f17),
    surface: bgSurface,
    onSurface: textPrimary,
    surfaceContainerLowest: bgDeepest,
    surfaceContainerLow: bgSurface,
    surfaceContainer: bgRaised,
    surfaceContainerHigh: bgRaised,
    surfaceContainerHighest: bgRaised,
    onSurfaceVariant: textSecondary,
    outline: borderStrong,
    outlineVariant: borderHairline,
    error: semanticNeg,
    onError: bgCanvas,
    surfaceTint: Colors.transparent,
  );
  OutlineInputBorder outline(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(rControl),
    borderSide: BorderSide(color: c, width: w),
  );
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    fontFamily: appFontFamily,
    fontFamilyFallback: appFontFallback,
    colorScheme: scheme,
  );
  return base.copyWith(
    scaffoldBackgroundColor: bgCanvas,
    canvasColor: bgSurface,
    dividerColor: borderHairline,
    hoverColor: textPrimary.withValues(alpha: .04),
    splashColor: textPrimary.withValues(alpha: .06),
    highlightColor: Colors.transparent,
    textTheme: base.textTheme.apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    ),
    iconTheme: const IconThemeData(color: textSecondary, size: 20),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: textPrimary,
        foregroundColor: bgCanvas,
        disabledBackgroundColor: bgRaised,
        disabledForegroundColor: textMuted,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rControl),
        ),
        elevation: 0,
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          fontFamily: appFontFamily,
          fontFamilyFallback: appFontFallback,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: bgRaised,
        foregroundColor: textPrimary,
        disabledForegroundColor: textMuted,
        side: const BorderSide(color: borderHairline),
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rControl),
        ),
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          fontFamily: appFontFamily,
          fontFamilyFallback: appFontFallback,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: textSecondary,
        disabledForegroundColor: textMuted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rControl),
        ),
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          fontFamily: appFontFamily,
          fontFamilyFallback: appFontFallback,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: textSecondary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rControl),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: bgDeepest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: outline(borderStrong),
      enabledBorder: outline(borderStrong),
      disabledBorder: outline(borderHairline),
      focusedBorder: outline(accentMint),
      errorBorder: outline(semanticNeg),
      focusedErrorBorder: outline(semanticNeg),
      hintStyle: const TextStyle(color: textMuted, fontSize: 13),
      labelStyle: const TextStyle(color: textSecondary, fontSize: 13),
      floatingLabelStyle: const TextStyle(color: textSecondary, fontSize: 13),
      helperStyle: const TextStyle(color: textMuted, fontSize: 12),
      errorStyle: const TextStyle(color: semanticNeg, fontSize: 12),
      prefixIconColor: textMuted,
      suffixIconColor: textMuted,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 60,
      backgroundColor: bgDeepest,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      indicatorColor: bgRaised,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(rControl),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? const TextStyle(
                fontSize: 12,
                color: textPrimary,
                fontWeight: FontWeight.w500,
              )
            : const TextStyle(
                fontSize: 12,
                color: textMuted,
                fontWeight: FontWeight.w400,
              ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 20,
          color: states.contains(WidgetState.selected)
              ? textPrimary
              : textMuted,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: bgSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(rCard),
        side: const BorderSide(color: borderHairline),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: bgSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(rDialog),
        side: const BorderSide(color: borderHairline),
      ),
      titleTextStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: textPrimary,
        fontFamily: appFontFamily,
        fontFamilyFallback: appFontFallback,
      ),
      contentTextStyle: const TextStyle(
        fontSize: 13,
        height: 1.5,
        color: textSecondary,
        fontFamily: appFontFamily,
        fontFamilyFallback: appFontFallback,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: borderHairline,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: bgRaised,
      contentTextStyle: const TextStyle(
        color: textPrimary,
        fontSize: 13,
        fontFamily: appFontFamily,
        fontFamilyFallback: appFontFallback,
      ),
      actionTextColor: accentMint,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(rControl),
        side: const BorderSide(color: borderStrong),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: bgRaised,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(rControl),
        side: const BorderSide(color: borderHairline),
      ),
      textStyle: const TextStyle(
        fontSize: 13,
        color: textPrimary,
        fontFamily: appFontFamily,
        fontFamilyFallback: appFontFallback,
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: const TextStyle(fontSize: 13, color: textPrimary),
      menuStyle: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(bgRaised),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(rControl),
            side: const BorderSide(color: borderHairline),
          ),
        ),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? accentMint
            : Colors.transparent,
      ),
      checkColor: const WidgetStatePropertyAll(Color(0xff091f17)),
      side: const BorderSide(color: textMuted, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rSm)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: bgRaised,
      selectedColor: bgRaised,
      side: const BorderSide(color: borderHairline),
      labelStyle: const TextStyle(fontSize: 12, color: textSecondary),
      secondaryLabelStyle: const TextStyle(fontSize: 12, color: textPrimary),
      checkmarkColor: accentMint,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(rChip),
      ),
    ),
    expansionTileTheme: const ExpansionTileThemeData(
      shape: Border(),
      collapsedShape: Border(),
      tilePadding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      iconColor: textSecondary,
      collapsedIconColor: textMuted,
      textColor: textPrimary,
      collapsedTextColor: textPrimary,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: textMuted,
      textColor: textPrimary,
      selectedColor: textPrimary,
      selectedTileColor: bgRaised,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: accentMint,
      linearTrackColor: bgRaised,
      circularTrackColor: bgRaised,
      linearMinHeight: 2,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? const Color(0xff091f17)
            : textMuted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? accentMint
            : bgDeepest,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.transparent
            : borderStrong,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: bgRaised,
        borderRadius: BorderRadius.circular(rSm),
        border: Border.all(color: borderStrong),
      ),
      textStyle: const TextStyle(fontSize: 12, color: textPrimary),
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: bgDeepest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(),
    ),
  );
}
