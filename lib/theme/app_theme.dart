import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// ─────────────────────────────────────────────────────────────
//  CLUBPING — PREMIUM DARK NEON THEME
// ─────────────────────────────────────────────────────────────

class AppColors {
  // Core palette (matching design)
  static const Color bg        = Color(0xFF0B0015);
  static const Color bg2       = Color(0xFF110020);
  static const Color bg3       = Color(0xFF18002E);
  static const Color card      = Color(0xFF1B0B2E);
  static const Color cardHigh  = Color(0xFF240D3C);
  static const Color primary   = Color(0xFF7B61FF);
  static const Color secondary = Color(0xFFFF3D81);
  static const Color accent    = Color(0xFF00E5FF);
  static const Color t1        = Color(0xFFF2EAFF);
  static const Color t2        = Color(0xFFBDA8D8);
  static const Color t3        = Color(0xFF7A5F9A);
  static const Color border    = Color(0x20C0A0FF);
  static const Color border2   = Color(0x40C0A0FF);
  static const Color glass     = Color(0x14FFFFFF);
  static const Color like      = Color(0xFF00E676);
  static const Color nope      = Color(0xFFFF3D57);

  // Extended neon palette (v5 screens)
  static const Color cyan      = Color(0xFF00F0FF);
  static const Color magenta   = Color(0xFFFF00AA);
  static const Color violet    = Color(0xFF9D00FF);
  static const Color gold      = Color(0xFFFFD700);
  static const Color green     = Color(0xFF00FF88);
  static const Color amberGlow = Color(0xFFFF8C00);
  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );

  // Backward-compat aliases (used across existing screens)
  static const Color background     = bg;
  static const Color surface        = card;
  static const Color surfaceVariant = bg2;
  static const Color textPrimary    = t1;
  static const Color textSecondary  = t2;
  static const Color textMuted      = t3;
  static const Color glowPurple     = primary;
  static const Color glowPink       = secondary;
  static const Color glowCyan       = accent;
  static const Color navBg          = bg2;
  static const Color navSelected    = primary;
  static const Color navUnselected  = t3;
  static const Color divider        = border;
  static const Color textOnDark     = t1;
  static const Color cardBg1        = bg3;
  static const Color cardBg2        = cardHigh;
}

const LinearGradient brandGradient = LinearGradient(
  colors: [Color(0xFF7B61FF), Color(0xFFBB44AA), Color(0xFFFF3D81)],
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
);

const LinearGradient brandGradientVert = LinearGradient(
  colors: [Color(0xFF7B61FF), Color(0xFFFF3D81)],
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
);

List<BoxShadow> neonGlow(Color color, {double intensity = 1.0}) => [
  BoxShadow(color: color.withValues(alpha: 0.50 * intensity), blurRadius: 20, spreadRadius: 2),
  BoxShadow(color: color.withValues(alpha: 0.25 * intensity), blurRadius: 40, spreadRadius: 6),
  BoxShadow(color: color.withValues(alpha: 0.10 * intensity), blurRadius: 80, spreadRadius: 12),
];

// Backward compat
List<BoxShadow> glowShadow(Color color, {double intensity = 1.0}) =>
    neonGlow(color, intensity: intensity);

List<BoxShadow> asymNeonGlow(Color color, {double intensity = 1.0, Offset bias = Offset.zero}) => [
  BoxShadow(color: color.withValues(alpha: 0.50 * intensity), blurRadius: 20, spreadRadius: 2, offset: bias),
  BoxShadow(color: color.withValues(alpha: 0.25 * intensity), blurRadius: 40, spreadRadius: 6),
  BoxShadow(color: color.withValues(alpha: 0.10 * intensity), blurRadius: 80, spreadRadius: 12),
];

List<Shadow> neonTextGlow(Color color, {double intensity = 1.0}) => [
  Shadow(color: color.withValues(alpha: 0.9 * intensity), blurRadius: 6),
  Shadow(color: color.withValues(alpha: 0.6 * intensity), blurRadius: 14),
  Shadow(color: color.withValues(alpha: 0.3 * intensity), blurRadius: 28),
];

double jitteredTracking(int seed, double base) {
  final n = math.sin(seed * 83.3 + 11.1) * 0.5 + 0.5;
  return base + (n - 0.5) * 0.8;
}

double jitteredIntensity(int seed, double base) {
  final noise = (math.sin(seed * 127.1 + 43.7) * 0.5 + 0.5);
  return (base * (0.82 + noise * 0.36)).clamp(0.05, 1.6);
}

List<BoxShadow> cardShadow = [
  BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, 4)),
  BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 32, offset: const Offset(0, 8)),
];

List<BoxShadow> get softShadow => cardShadow;

// ── Profile card shared dimensions ────────────────────────────
// These constants are the single source of truth for card sizing.
// Both the Discover swipe cards and the signup photo preview use them
// so the user sees exactly how their photo will appear to others.
const double kProfileCardRadius      = 28.0;
const double kProfileCardInnerRadius = 27.0; // ClipRRect sits 1pt inside border
/// Portrait aspect ratio matching a full-screen phone swipe card (~9:16).
const double kProfileCardAspectRatio = 9.0 / 16.0;

class AppTheme {
  static ThemeData get dark {
    final base = ThemeData.dark();
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: const ColorScheme.dark(
        surface: AppColors.card,
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        tertiary: AppColors.accent,
        onSurface: AppColors.t1,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        error: AppColors.nope,
      ),
      textTheme: GoogleFonts.nunitoTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.nunito(fontSize: 36, fontWeight: FontWeight.w800, color: AppColors.t1),
        displayMedium: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.t1),
        headlineLarge: GoogleFonts.nunito(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.t1),
        headlineMedium: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.t1),
        headlineSmall: GoogleFonts.nunito(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.t1),
        bodyLarge: GoogleFonts.nunito(fontSize: 16, color: AppColors.t1, height: 1.5),
        bodyMedium: GoogleFonts.nunito(fontSize: 14, color: AppColors.t2, height: 1.5),
        bodySmall: GoogleFonts.nunito(fontSize: 12, color: AppColors.t3),
        labelLarge: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.t1),
        labelMedium: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.t2),
        labelSmall: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.t3),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.t1),
        iconTheme: const IconThemeData(color: AppColors.t2),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.border2)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        hintStyle: GoogleFonts.nunito(color: AppColors.t3, fontSize: 15),
        labelStyle: GoogleFonts.nunito(color: AppColors.t2, fontSize: 14),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          textStyle: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.primary.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith((s) {
          final on = s.contains(WidgetState.selected);
          return GoogleFonts.nunito(
            fontSize: 11,
            fontWeight: on ? FontWeight.w600 : FontWeight.w400,
            color: on ? AppColors.primary : AppColors.t3,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((s) {
          final on = s.contains(WidgetState.selected);
          return IconThemeData(color: on ? AppColors.primary : AppColors.t3, size: 24);
        }),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.card,
        labelStyle: GoogleFonts.nunito(fontSize: 12, color: AppColors.t2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }

  static ThemeData get light => dark;
}
