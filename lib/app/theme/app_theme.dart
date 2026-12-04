import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Extra tokens that ColorScheme does not cover.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.sidebarBackground,
    required this.sidebarForeground,
    required this.sidebarMuted,
    required this.sidebarActiveBackground,
    required this.sidebarActiveForeground,
    required this.sidebarAccent,
    required this.heading,
    required this.inputBorder,
    required this.cardShadow,
    required this.success,
    required this.successSurface,
    required this.danger,
    required this.dangerSurface,
    required this.warning,
    required this.info,
    required this.mutedSurface,
    required this.brandPanel,
    required this.dashedBorder,
    required this.placeholderPanel,
  });

  final Color sidebarBackground;
  final Color sidebarForeground;
  final Color sidebarMuted;
  final Color sidebarActiveBackground;
  final Color sidebarActiveForeground;
  final Color sidebarAccent;
  final Color heading;
  final Color inputBorder;
  final Color cardShadow;
  final Color success;
  final Color successSurface;
  final Color danger;
  final Color dangerSurface;
  final Color warning;
  final Color info;
  final Color mutedSurface;
  final Color brandPanel;
  final Color dashedBorder;
  final Color placeholderPanel;

  static const Color primaryBlue = Color(0xFF1E5AA8);

  static const AppTokens corporateTrust = AppTokens(
    sidebarBackground: Color(0xFFFFFFFF),
    sidebarForeground: Color(0xFF13244A),
    sidebarMuted: Color(0xFF5B6B86),
    sidebarActiveBackground: Color(0xFFE8F1FB),
    sidebarActiveForeground: primaryBlue,
    sidebarAccent: primaryBlue,
    heading: Color(0xFF0D1B3E),
    inputBorder: Color(0xFFC5D0DE),
    cardShadow: Color(0x1A0D1B3E),
    success: Color(0xFF1B7A4E),
    successSurface: Color(0xFFE6F6EE),
    danger: Color(0xFFC62828),
    dangerSurface: Color(0xFFFDECEA),
    warning: Color(0xFFC47A00),
    info: primaryBlue,
    mutedSurface: Color(0xFFF4F6FA),
    brandPanel: Color(0xFF0B1220),
    dashedBorder: Color(0xFFB7C4D6),
    placeholderPanel: Color(0xFF111A2E),
  );

  static const AppTokens midnightBlue = AppTokens(
    sidebarBackground: Color(0xFF111827),
    sidebarForeground: Color(0xFFE8EEF8),
    sidebarMuted: Color(0xFF9AA8C2),
    sidebarActiveBackground: Color(0xFF16315A),
    sidebarActiveForeground: Color(0xFFFFFFFF),
    sidebarAccent: Color(0xFF3B82F6),
    heading: Color(0xFFF4F7FC),
    inputBorder: Color(0xFF3A4A68),
    cardShadow: Color(0x66000000),
    success: Color(0xFF3DDC84),
    successSurface: Color(0xFF123526),
    danger: Color(0xFFFF6B6B),
    dangerSurface: Color(0xFF3A1518),
    warning: Color(0xFFFFC857),
    info: Color(0xFF6BA4E8),
    mutedSurface: Color(0xFF182335),
    brandPanel: Color(0xFF070C16),
    dashedBorder: Color(0xFF3A4A68),
    placeholderPanel: Color(0xFF0E1730),
  );

  @override
  AppTokens copyWith({
    Color? sidebarBackground,
    Color? sidebarForeground,
    Color? sidebarMuted,
    Color? sidebarActiveBackground,
    Color? sidebarActiveForeground,
    Color? sidebarAccent,
    Color? heading,
    Color? inputBorder,
    Color? cardShadow,
    Color? success,
    Color? successSurface,
    Color? danger,
    Color? dangerSurface,
    Color? warning,
    Color? info,
    Color? mutedSurface,
    Color? brandPanel,
    Color? dashedBorder,
    Color? placeholderPanel,
  }) {
    return AppTokens(
      sidebarBackground: sidebarBackground ?? this.sidebarBackground,
      sidebarForeground: sidebarForeground ?? this.sidebarForeground,
      sidebarMuted: sidebarMuted ?? this.sidebarMuted,
      sidebarActiveBackground:
          sidebarActiveBackground ?? this.sidebarActiveBackground,
      sidebarActiveForeground:
          sidebarActiveForeground ?? this.sidebarActiveForeground,
      sidebarAccent: sidebarAccent ?? this.sidebarAccent,
      heading: heading ?? this.heading,
      inputBorder: inputBorder ?? this.inputBorder,
      cardShadow: cardShadow ?? this.cardShadow,
      success: success ?? this.success,
      successSurface: successSurface ?? this.successSurface,
      danger: danger ?? this.danger,
      dangerSurface: dangerSurface ?? this.dangerSurface,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      mutedSurface: mutedSurface ?? this.mutedSurface,
      brandPanel: brandPanel ?? this.brandPanel,
      dashedBorder: dashedBorder ?? this.dashedBorder,
      placeholderPanel: placeholderPanel ?? this.placeholderPanel,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      sidebarBackground:
          Color.lerp(sidebarBackground, other.sidebarBackground, t)!,
      sidebarForeground:
          Color.lerp(sidebarForeground, other.sidebarForeground, t)!,
      sidebarMuted: Color.lerp(sidebarMuted, other.sidebarMuted, t)!,
      sidebarActiveBackground: Color.lerp(
          sidebarActiveBackground, other.sidebarActiveBackground, t)!,
      sidebarActiveForeground: Color.lerp(
          sidebarActiveForeground, other.sidebarActiveForeground, t)!,
      sidebarAccent: Color.lerp(sidebarAccent, other.sidebarAccent, t)!,
      heading: Color.lerp(heading, other.heading, t)!,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSurface: Color.lerp(dangerSurface, other.dangerSurface, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      mutedSurface: Color.lerp(mutedSurface, other.mutedSurface, t)!,
      brandPanel: Color.lerp(brandPanel, other.brandPanel, t)!,
      dashedBorder: Color.lerp(dashedBorder, other.dashedBorder, t)!,
      placeholderPanel:
          Color.lerp(placeholderPanel, other.placeholderPanel, t)!,
    );
  }
}

extension AppTokensX on BuildContext {
  AppTokens get tokens =>
      Theme.of(this).extension<AppTokens>() ?? AppTokens.corporateTrust;
}

class AppTheme {
  static TextTheme _textTheme(ColorScheme scheme) {
    final base = GoogleFonts.interTextTheme();
    return base.copyWith(
      headlineLarge: GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      headlineMedium: GoogleFonts.inter(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      titleLarge: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      bodyLarge: GoogleFonts.inter(fontSize: 14, color: scheme.onSurface),
      bodyMedium: GoogleFonts.inter(fontSize: 13, color: scheme.onSurface),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        color: scheme.onSurface.withValues(alpha: 0.7),
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );
  }

  static ThemeData _base({
    required Brightness brightness,
    required ColorScheme scheme,
    required AppTokens tokens,
  }) {
    final radius = BorderRadius.circular(10);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      cardColor: scheme.surfaceContainerLowest,
      dividerColor: scheme.outlineVariant,
      extensions: [tokens],
      textTheme: _textTheme(scheme),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLowest,
        foregroundColor: tokens.heading,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: tokens.heading,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outlineVariant),
        ),
        shadowColor: tokens.cardShadow,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.danger),
        ),
        hintStyle: GoogleFonts.inter(
          color: scheme.onSurface.withValues(alpha: 0.45),
          fontSize: 13,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle:
              GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.heading,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: tokens.inputBorder),
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return scheme.primary;
          return scheme.surface;
        }),
        side: BorderSide(color: tokens.inputBorder, width: 1.4),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.mutedSurface,
        labelStyle:
            GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      tabBarTheme: TabBarThemeData(
        indicatorColor: scheme.primary,
        labelColor: scheme.primary,
        unselectedLabelColor: scheme.onSurface.withValues(alpha: 0.55),
        labelStyle:
            GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
        unselectedLabelStyle: GoogleFonts.inter(fontWeight: FontWeight.w500),
        dividerColor: scheme.outlineVariant,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.surfaceContainerHighest,
        contentTextStyle: GoogleFonts.inter(color: scheme.onSurface),
      ),
      iconTheme: IconThemeData(color: scheme.onSurface.withValues(alpha: 0.8)),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(tokens.mutedSurface),
        headingTextStyle: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: scheme.onSurface.withValues(alpha: 0.7),
        ),
        dataTextStyle: GoogleFonts.inter(fontSize: 13, color: scheme.onSurface),
      ),
    );
  }

  /// Light mode — Corporate Trust
  static ThemeData get corporateTrustLight {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppTokens.primaryBlue,
      onPrimary: Color(0xFFFFFFFF),
      secondary: Color(0xFF2E6BB5),
      onSecondary: Color(0xFFFFFFFF),
      error: Color(0xFFC62828),
      onError: Color(0xFFFFFFFF),
      surface: Color(0xFFF4F6FA),
      onSurface: Color(0xFF1A2744),
      surfaceContainerLowest: Color(0xFFFFFFFF),
      surfaceContainerLow: Color(0xFFF8FAFD),
      surfaceContainerHighest: Color(0xFFE7EEF7),
      outline: Color(0xFFC5D0DE),
      outlineVariant: Color(0xFFE1E7F0),
    );
    return _base(
      brightness: Brightness.light,
      scheme: scheme,
      tokens: AppTokens.corporateTrust,
    );
  }

  /// Dark mode — Midnight Blue
  static ThemeData get midnightBlueDark {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF3B82F6),
      onPrimary: Color(0xFFFFFFFF),
      secondary: Color(0xFF60A5FA),
      onSecondary: Color(0xFFFFFFFF),
      error: Color(0xFFFF6B6B),
      onError: Color(0xFF2A0B0D),
      surface: Color(0xFF0D1017),
      onSurface: Color(0xFFE8EDF5),
      surfaceContainerLowest: Color(0xFF202B3B),
      surfaceContainerLow: Color(0xFF111827),
      surfaceContainerHighest: Color(0xFF273449),
      outline: Color(0xFF35445A),
      outlineVariant: Color(0xFF273449),
    );
    return _base(
      brightness: Brightness.dark,
      scheme: scheme,
      tokens: AppTokens.midnightBlue,
    );
  }
}
