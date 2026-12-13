import 'package:flutter/material.dart';

/// Single source of truth for the app's look. Values come from the Stitch
/// "Collegiate Pulse" (light) and "Collegiate Pulse Dark" design.md files.
///
/// main.dart:
///   MaterialApp(
///     theme: AppTheme.lightTheme,
///     darkTheme: AppTheme.darkTheme,
///     themeMode: themeController.themeMode,
///   )
///
/// Widgets (never hardcode colours / sizes in screens):
///   context.colors.primary
///   context.textStyles.headlineMedium
///   context.campus.card
///   context.campus.success.container
///   AppRadius.lg, AppSpacing.md

// ═════════════════════ Design tokens that don't change with theme ═════════════════════

/// `rounded` tokens from design.md.
class AppRadius {
  AppRadius._();
  static const double sm = 4; // 0.25rem
  static const double base = 8; // 0.5rem  (inputs, small controls)
  static const double md = 12; // 0.75rem
  static const double lg = 16; // 1rem    (cards)
  static const double xl = 24; // 1.5rem  (large containers, sheets)
  static const double full = 9999; // pills, badges, CTAs
}

/// `spacing` tokens from design.md (4/8 px rhythm).
class AppSpacing {
  AppSpacing._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16; // default card padding
  static const double lg = 24;
  static const double xl = 32;

  static const double gutterSm = 12;
  static const double gutter = 16;
  static const double gutterLg = 20;
  static const double margin = 16; // screen edge margin (mobile)
}

// ═════════════════════════════════ Themes ═════════════════════════════════

class AppTheme {
  AppTheme._(); // static-only class, no instances

  // Bundled in assets/fonts/ and declared in pubspec.yaml.
  // Stitch typography: Red Hat Display for titles, Radio Canada Big for
  // body text, Red Hat Mono for room numbers, codes and times.
  static const String _fontFamily = 'RadioCanadaBig';
  static const String _displayFamily = 'RedHatDisplay';
  static const String monoFamily = 'RedHatMono';
  static const Color darkAppBarBackground = Color(0xFF4E2683);
  static const Color darkCardBackground = Color(0xFF151C28);

  /// For room numbers, course codes and clock times.
  static const TextStyle mono = TextStyle(
    fontFamily: monoFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 18 / 13,
  );

  // ──────────────── Deprecated bridges (old screens) ─────────────────
  // Keep existing screens compiling while you migrate them. The analyzer
  // flags every usage so you can find them all.
  @Deprecated('Use Theme.of(context).colorScheme.primary')
  static const Color primary = Color(0xFF4E2683);

  @Deprecated('Use Theme.of(context).scaffoldBackgroundColor')
  static const Color background = Color(0xFFF9F9FF);

  // No colour on purpose: the colour is inherited from the active theme.
  @Deprecated('Use Theme.of(context).textTheme.headlineMedium')
  static const TextStyle heading = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
  );

  @Deprecated('Use Theme.of(context).textTheme.bodyLarge')
  static const TextStyle paragraph = TextStyle(fontSize: 16);

  // ───────────────────────── Light colour scheme ─────────────────────────
  // Every value is a token from the Stitch "COMSATS Campus Assistant" design
  // system (deep royal purple and academic blue).
  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF37066C),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF4E2683),
    onPrimaryContainer: Color(0xFFFFFFFF),
    secondary: Color(0xFF0F5FAA),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFD4E3FF),
    onSecondaryContainer: Color(0xFF00315D),
    tertiary: Color(0xFF3A2200),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFFDDB7),
    onTertiaryContainer: Color(0xFF2A1700),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD5),
    onErrorContainer: Color(0xFF930009),
    surface: Color(0xFFF9F9FF),
    onSurface: Color(0xFF151C28),
    onSurfaceVariant: Color(0xFF4A4451),
    outline: Color(0xFF7C7482),
    outlineVariant: Color(0xFFCCC3D2),
    inverseSurface: Color(0xFF2A313E),
    onInverseSurface: Color(0xFFECF0FF),
    inversePrimary: Color(0xFFD7BAFF),
    surfaceTint: Color(0xFF4E2683),
    surfaceDim: Color(0xFFD3DAEB),
    surfaceBright: Color(0xFFFFFFFF),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF0F3FF),
    surfaceContainer: Color(0xFFE7EEFF),
    surfaceContainerHigh: Color(0xFFE1E8FA),
    surfaceContainerHighest: Color(0xFFDCE2F4),
  );

  // ───────────────────────── Dark colour scheme ──────────────────────────
  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFD7BAFF),
    onPrimary: Color(0xFF411676),
    primaryContainer: Color(0xFF4E2683),
    onPrimaryContainer: Color(0xFFEDDCFF),
    secondary: Color(0xFFA4C9FF),
    onSecondary: Color(0xFF00315D),
    secondaryContainer: Color(0xFF004884),
    onSecondaryContainer: Color(0xFFD4E3FF),
    tertiary: Color(0xFFF2BD7C),
    onTertiary: Color(0xFF462A00),
    tertiaryContainer: Color(0xFF583600),
    onTertiaryContainer: Color(0xFFFFDDB7),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690004),
    errorContainer: Color(0xFF930009),
    onErrorContainer: Color(0xFFFFDAD5),
    surface: Color(0xFF0C1420),
    onSurface: Color(0xFFDCE2F4),
    onSurfaceVariant: Color(0xFFCCC3D2),
    outline: Color(0xFF968E9C),
    outlineVariant: Color(0xFF4A4451),
    inverseSurface: Color(0xFFDCE2F4),
    onInverseSurface: Color(0xFF2A313E),
    inversePrimary: Color(0xFF714AA7),
    surfaceTint: Color(0xFFD7BAFF),
    surfaceDim: Color(0xFF0C1420),
    surfaceBright: Color(0xFF323947),
    surfaceContainerLowest: Color(0xFF070E1A),
    surfaceContainerLow: Color(0xFF151C28),
    surfaceContainer: Color(0xFF19202C),
    surfaceContainerHigh: Color(0xFF232A37),
    surfaceContainerHighest: Color(0xFF2E3542),
  );

  // ─────────────── Custom colours Material has no slot for ───────────────
  // Card surface/border/shadow and the info / success / warning families.
  // Values come from the "Components" and "Elevation" sections of design.md.

  /// A translucent colour laid over a base, as an opaque colour
  /// (CSS-style rgba on top of the card).
  static Color _tint(Color color, Color over, double opacity) =>
      Color.alphaBlend(color.withAlpha((opacity * 255).round()), over);

  static final CampusColors _lightCampus = CampusColors(
    card: _lightScheme.surfaceContainerLowest, // pure white on the canvas
    cardBorder: const Color(0xFFE2D5F3), // border-purple
    cardShadows: const [
      BoxShadow(
        color: Color(0x0F4E2683), // purple tint, 6%
        blurRadius: 8,
        spreadRadius: -2,
        offset: Offset(0, 2),
      ),
    ],
    info: const AccentColors(
      container: Color(0xFFD4E3FF),
      onContainer: Color(0xFF00315D),
      border: Color(0xFFA4C9FF),
    ),
    success: AccentColors(
      container: const Color(0xFFC5FFCA),
      onContainer: const Color(0xFF00531F),
      border: _tint(const Color(0xFF006D30), const Color(0xFFC5FFCA), 0.35),
    ),
    warning: AccentColors(
      container: const Color(0xFFFFDCC3),
      onContainer: const Color(0xFF5E2F00),
      border: _tint(const Color(0xFF904D00), const Color(0xFFFFDCC3), 0.35),
    ),
    danger: AccentColors(
      container: const Color(0xFFFFDAD5),
      onContainer: const Color(0xFF930009),
      border: _tint(const Color(0xFFBA1A1A), const Color(0xFFFFDAD5), 0.35),
    ),
    neutral: const AccentColors(
      container: Color(0xFFE9DFEF), // surface-variant
      onContainer: Color(0xFF4A4451),
      border: Color(0xFFCCC3D2),
    ),
  );

  static final CampusColors _darkCampus = CampusColors(
    card: _darkScheme.surfaceContainerLow,
    cardBorder: const Color(0xFF3A3441),
    cardShadows: const [
      BoxShadow(
        color: Color(0x66000000),
        blurRadius: 12,
        spreadRadius: -2,
        offset: Offset(0, 4),
      ),
    ],
    info: AccentColors(
      container: const Color(0xFF004884),
      onContainer: const Color(0xFFD4E3FF),
      border: _tint(const Color(0xFFA4C9FF), const Color(0xFF004884), 0.35),
    ),
    success: AccentColors(
      container: const Color(0xFF005323),
      onContainer: const Color(0xFFC5FFCA),
      border: _tint(const Color(0xFF79DB8D), const Color(0xFF005323), 0.35),
    ),
    warning: AccentColors(
      container: const Color(0xFF6E3900),
      onContainer: const Color(0xFFFFDCC3),
      border: _tint(const Color(0xFFFFB77D), const Color(0xFF6E3900), 0.35),
    ),
    danger: AccentColors(
      container: const Color(0xFF930009),
      onContainer: const Color(0xFFFFDAD5),
      border: _tint(const Color(0xFFFFB4AB), const Color(0xFF930009), 0.35),
    ),
    neutral: AccentColors(
      container: _darkScheme.surfaceContainerHigh,
      onContainer: const Color(0xFFCCC3D2),
      border: _darkScheme.outlineVariant,
    ),
  );

  // ───────────────────────── Public themes ───────────────────────────
  static final ThemeData lightTheme = _build(
    scheme: _lightScheme,
    campus: _lightCampus,
  );

  static final ThemeData darkTheme = _build(
    scheme: _darkScheme,
    campus: _darkCampus,
  );

  // ───────────────────────── Typography ──────────────────────────────
  // design.md gives px size, weight, line-height (px) and letter-spacing (em).
  // Flutter wants height as a multiple of size and spacing in px.
  static TextStyle _style(
    double size,
    FontWeight weight,
    double lineHeightPx,
    double letterSpacingEm,
  ) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      height: lineHeightPx / size,
      letterSpacing: size * letterSpacingEm,
    );
  }

  // ───────────────────────── Shared builder ──────────────────────────
  // Both themes come from the same code, so they can never drift apart
  // structurally; only the colours differ.
  static ThemeData _build({
    required ColorScheme scheme,
    required CampusColors campus,
  }) {
    final isDark = scheme.brightness == Brightness.dark;

    // Sizes/weights only; colours are applied from the scheme below.
    final base = TextTheme(
      displaySmall: _style(
        28,
        FontWeight.w700,
        34,
        -0.014,
      ), // display-lg-mobile
      headlineLarge: _style(24, FontWeight.w700, 30, -0.01), // headline-lg
      headlineMedium: _style(20, FontWeight.w600, 26, -0.007), // headline-md
      headlineSmall: _style(18, FontWeight.w600, 24, 0), // headline-sm
      // Material widgets read title* (app bar, list tiles).
      titleLarge: _style(18, FontWeight.w600, 24, 0),
      titleMedium: _style(16, FontWeight.w600, 22, 0), // title-lg
      titleSmall: _style(14, FontWeight.w600, 20, 0.007), // title-md
      bodyLarge: _style(16, FontWeight.w400, 24, 0), // body-lg
      bodyMedium: _style(14, FontWeight.w400, 20, 0.007), // body-md
      bodySmall: _style(12, FontWeight.w400, 18, 0.0125), // body-sm
      labelLarge: _style(14, FontWeight.w600, 20, 0.007), // label-lg
      labelMedium: _style(12, FontWeight.w600, 16, 0.0167), // label-md
      labelSmall: _style(11, FontWeight.w600, 14, 0.027), // label-sm
    );

    final colored = base.apply(
      fontFamily: _fontFamily,
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    // Metadata-style text is quieter than body text; titles use the display
    // family.
    final text = colored.copyWith(
      displaySmall: colored.displaySmall?.copyWith(fontFamily: _displayFamily),
      headlineLarge: colored.headlineLarge?.copyWith(
        fontFamily: _displayFamily,
      ),
      headlineMedium: colored.headlineMedium?.copyWith(
        fontFamily: _displayFamily,
      ),
      headlineSmall: colored.headlineSmall?.copyWith(
        fontFamily: _displayFamily,
      ),
      titleLarge: colored.titleLarge?.copyWith(fontFamily: _displayFamily),
      titleMedium: colored.titleMedium?.copyWith(fontFamily: _displayFamily),
      bodySmall: colored.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      labelMedium: colored.labelMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      labelSmall: colored.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
    );

    final navBackground = isDark
        ? scheme.surfaceContainerHigh
        : scheme.surfaceContainerLowest;

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.base),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );

    final pillButtonStyle = ButtonStyle(
      backgroundColor: WidgetStatePropertyAll(scheme.primary),
      foregroundColor: WidgetStatePropertyAll(scheme.onPrimary),
      elevation: const WidgetStatePropertyAll(0),
      minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      ),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      textStyle: WidgetStatePropertyAll(text.labelLarge),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: _fontFamily,
      colorScheme: scheme,
      primaryColor: scheme.primary,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text,
      extensions: [campus],
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),

      // Light: navy bar. Dark: deeper blue for contrast with the bottom bar.
      appBarTheme: AppBarTheme(
        backgroundColor: isDark
            ? darkAppBarBackground
            : scheme.primaryContainer,
        foregroundColor: isDark ? scheme.onSurface : scheme.onPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge?.copyWith(color: Colors.white),
      ),

      // Bottom bar (BottomNavigationBar)
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        type: BottomNavigationBarType.fixed,
        backgroundColor: navBackground,
        selectedItemColor: scheme.primary,
        unselectedItemColor: scheme.onSurfaceVariant,
        showUnselectedLabels: true,
        selectedLabelStyle: text.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: text.labelMedium,
      ),

      // Same idea for the Material 3 NavigationBar, in case you switch
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBackground,
        indicatorColor: campus.info.container,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? campus.info.onContainer
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),

      // Text inputs: 48px tall, 8px radius, 2px primary outline on focus
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? scheme.surfaceContainerLowest : scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),

      // Search bar: pill, card-coloured, no elevation
      searchBarTheme: SearchBarThemeData(
        backgroundColor: WidgetStatePropertyAll(campus.card),
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(
          StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
        ),
      ),

      // Primary CTAs: pill, 48px min height, 24px horizontal padding
      elevatedButtonTheme: ElevatedButtonThemeData(style: pillButtonStyle),
      filledButtonTheme: FilledButtonThemeData(style: pillButtonStyle),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurface,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.primary),
      ),

      // Quick-filter chips: pill shaped
      chipTheme: ChipThemeData(
        backgroundColor: campus.card,
        selectedColor: campus.info.container,
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
        labelStyle: text.labelLarge?.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: text.labelLarge?.copyWith(
          color: campus.info.onContainer,
        ),
        checkmarkColor: campus.info.onContainer,
      ),

      // Checkbox 20px-style: 4px corners, 1.5px border, filled when checked
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            width: 1.5,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.outline,
          ),
        ),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(scheme.onPrimary),
      ),

      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.outline,
        ),
      ),

      // Cards: flat, 16px corners, 1px border (shadows come from
      // context.campus.cardShadows when a screen wants Level 1 elevation).
      cardTheme: CardThemeData(
        color: campus.card,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm / 2),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: campus.cardBorder),
        ),
      ),

      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: const StadiumBorder(),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
    );
  }
}

// ═════════════════════ Custom colour palette (ThemeExtension) ═════════════════════

/// The meaning of a status, independent of colour. Screens pick a tone
/// (a free room is success, a room in class is danger) and the theme
/// decides the actual colours for light and dark mode.
enum StatusTone { success, warning, danger, info, neutral }

/// One colour "family": background, foreground and border that go together.
@immutable
class AccentColors {
  const AccentColors({
    required this.container,
    required this.onContainer,
    required this.border,
  });

  final Color container; // tile / badge background
  final Color onContainer; // icon / text drawn on top
  final Color border;

  AccentColors copyWith({Color? container, Color? onContainer, Color? border}) {
    return AccentColors(
      container: container ?? this.container,
      onContainer: onContainer ?? this.onContainer,
      border: border ?? this.border,
    );
  }

  static AccentColors lerp(AccentColors a, AccentColors b, double t) {
    return AccentColors(
      container: Color.lerp(a.container, b.container, t)!,
      onContainer: Color.lerp(a.onContainer, b.onContainer, t)!,
      border: Color.lerp(a.border, b.border, t)!,
    );
  }
}

/// App-specific tokens that Material's ColorScheme has no slot for.
/// Registered in ThemeData(extensions: [...]) and read via context.campus.
@immutable
class CampusColors extends ThemeExtension<CampusColors> {
  const CampusColors({
    required this.card,
    required this.cardBorder,
    required this.cardShadows,
    required this.info,
    required this.success,
    required this.warning,
    required this.danger,
    required this.neutral,
  });

  final Color card; // Level 1 card / content block background
  final Color cardBorder; // 1px outline around cards
  final List<BoxShadow> cardShadows; // Level 1 elevation

  final AccentColors info; // blue: map, notices, tags
  final AccentColors success; // green: live / open / "Active"
  final AccentColors warning; // orange: deadlines, discounts, canteen
  final AccentColors danger; // red: busy / in class, sold out, urgent
  final AccentColors neutral; // grey: closed, collected, expired

  /// Colours for a [StatusTone], used by StatusBadge and status tiles.
  AccentColors tone(StatusTone tone) => switch (tone) {
    StatusTone.success => success,
    StatusTone.warning => warning,
    StatusTone.danger => danger,
    StatusTone.info => info,
    StatusTone.neutral => neutral,
  };

  @override
  CampusColors copyWith({
    Color? card,
    Color? cardBorder,
    List<BoxShadow>? cardShadows,
    AccentColors? info,
    AccentColors? success,
    AccentColors? warning,
    AccentColors? danger,
    AccentColors? neutral,
  }) {
    return CampusColors(
      card: card ?? this.card,
      cardBorder: cardBorder ?? this.cardBorder,
      cardShadows: cardShadows ?? this.cardShadows,
      info: info ?? this.info,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      neutral: neutral ?? this.neutral,
    );
  }

  // Called by Flutter while animating between light and dark
  @override
  CampusColors lerp(ThemeExtension<CampusColors>? other, double t) {
    if (other is! CampusColors) return this;
    return CampusColors(
      card: Color.lerp(card, other.card, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      cardShadows:
          BoxShadow.lerpList(cardShadows, other.cardShadows, t) ?? cardShadows,
      info: AccentColors.lerp(info, other.info, t),
      success: AccentColors.lerp(success, other.success, t),
      warning: AccentColors.lerp(warning, other.warning, t),
      danger: AccentColors.lerp(danger, other.danger, t),
      neutral: AccentColors.lerp(neutral, other.neutral, t),
    );
  }
}

// ═════════════════════ Short accessors for widgets ═════════════════════

extension AppThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textStyles => Theme.of(this).textTheme;
  CampusColors get campus => Theme.of(this).extension<CampusColors>()!;
}
