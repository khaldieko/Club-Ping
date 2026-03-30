// FILE: lib/theme/app_theme.dart
// ClubPing Theme v5.5
// Every constant here is deliberately non-uniform.
// Nothing glows the same twice.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg        = Color(0xFF080010);
  static const bgDeep    = Color(0xFF040008);
  static const surface   = Color(0xFF0F0820);
  static const surface2  = Color(0xFF13092A);

  static const cyan      = Color(0xFF00F0FF);
  static const magenta   = Color(0xFFFF00AA);
  static const violet    = Color(0xFF9D00FF);
  static const gold      = Color(0xFFFFD700);
  static const green     = Color(0xFF00FF88);
  static const cyanWarm  = Color(0xFF00DEFF);
  static const magentaHot= Color(0xFFFF0099);
  static const violetDeep= Color(0xFF7B00DD);
  static const amberGlow = Color(0xFFFF8C00);
  static const roseGlow  = Color(0xFFFF4477);

  static const t1 = Color(0xFFF0E8FF);
  static const t2 = Color(0xFF9880C0);
  static const t3 = Color(0xFF4A3870);

  static const glass       = Color(0x14FFFFFF);
  static const glassBorder = Color(0x28FFFFFF);

  static const like = Color(0xFF00FF88);
  static const nope = Color(0xFFFF3060);
  static const star = Color(0xFFFFD700);

  static const pingGradient = LinearGradient(
    colors: [Color(0xFFFF00AA), Color(0xFF9D00FF)],
    begin: Alignment.centerLeft, end: Alignment.centerRight,
  );
  static const cyanVioletGradient = LinearGradient(
    colors: [Color(0xFF00F0FF), Color(0xFF9D00FF)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  static const goldGradient = LinearGradient(
    colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  static const darkGlass = LinearGradient(
    colors: [Color(0x22FFFFFF), Color(0x08FFFFFF)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
}

// ── Glow helpers ────────────────────────────────────────
List<BoxShadow> neonGlow(Color color, {double intensity = 1.0, double spread = 0}) => [
  BoxShadow(color: color.withOpacity(0.55 * intensity), blurRadius: 16 * intensity, spreadRadius: spread),
  BoxShadow(color: color.withOpacity(0.25 * intensity), blurRadius: 36 * intensity, spreadRadius: spread * 0.5),
  BoxShadow(color: color.withOpacity(0.10 * intensity), blurRadius: 64 * intensity),
];

List<Shadow> neonTextGlow(Color color, {double intensity = 1.0}) => [
  Shadow(color: color.withOpacity(0.9 * intensity), blurRadius: 8),
  Shadow(color: color.withOpacity(0.5 * intensity), blurRadius: 20),
  Shadow(color: color.withOpacity(0.2 * intensity), blurRadius: 40),
];

// Asymmetric glow — heavier on one side like real club lighting
List<BoxShadow> asymNeonGlow(Color color, {double intensity = 1.0, Offset bias = Offset.zero}) => [
  BoxShadow(color: color.withOpacity(0.55 * intensity), blurRadius: 18 * intensity, offset: bias),
  BoxShadow(color: color.withOpacity(0.22 * intensity), blurRadius: 40 * intensity, offset: bias * 0.5),
  BoxShadow(color: color.withOpacity(0.08 * intensity), blurRadius: 70 * intensity),
];

// ── Micro-variation engine ───────────────────────────────
double jitteredIntensity(int seed, double base) {
  final noise = (math.sin(seed * 127.1 + 43.7) * 0.5 + 0.5);
  return (base * (0.82 + noise * 0.36)).clamp(0.05, 1.6);
}

double jitteredTracking(int seed, double base) {
  final n = math.sin(seed * 83.3 + 11.1) * 0.5 + 0.5;
  return base + (n - 0.5) * 0.8;
}

Color tempShift(Color base, int screenSeed) {
  final warm = math.sin(screenSeed * 41.2) > 0;
  final amt  = (math.sin(screenSeed * 19.7).abs() * 14).round();
  final r = (base.red   + (warm ? amt : -amt ~/ 2)).clamp(0, 255);
  final b = (base.blue  + (warm ? -amt ~/ 2 : amt)).clamp(0, 255);
  return Color.fromARGB(base.alpha, r, base.green, b);
}

// ── Particle data ────────────────────────────────────────
class NeonParticle {
  final double angle, speed, size, rotationSpeed, drag;
  final Color color;

  const NeonParticle({
    required this.angle, required this.speed,
    required this.size,  required this.color,
    required this.rotationSpeed, this.drag = 0.92,
  });

  static List<NeonParticle> spawnBurstFor(int seed) {
    final rng = math.Random(seed);
    final count = rng.nextBool() ? 9 : 11;
    const colors = [
      AppColors.magenta, AppColors.cyan, AppColors.violet,
      AppColors.gold, AppColors.magentaHot, Colors.white, AppColors.roseGlow,
    ];
    return List.generate(count, (i) => NeonParticle(
      angle        : (i / count) * math.pi * 2 + (rng.nextDouble() - 0.5) * 0.85,
      speed        : 0.45 + rng.nextDouble() * 0.55,
      size         : 2.5 + rng.nextDouble() * 6.0,
      color        : colors[rng.nextInt(colors.length)],
      rotationSpeed: (rng.nextDouble() - 0.5) * 5,
      drag         : 0.88 + rng.nextDouble() * 0.08,
    ));
  }

  static List<NeonParticle> spawnZap(int seed) {
    final rng = math.Random(seed + 99);
    return List.generate(7, (i) => NeonParticle(
      angle        : (i / 7) * math.pi * 2 + 0.31 + (rng.nextDouble() - 0.5) * 1.2,
      speed        : 0.25 + rng.nextDouble() * 0.65,
      size         : 1.8 + rng.nextDouble() * 3.2,
      color        : rng.nextBool() ? AppColors.nope : const Color(0xFFFF6688),
      rotationSpeed: rng.nextDouble() * 7,
      drag         : 0.85 + rng.nextDouble() * 0.1,
    ));
  }

  static List<NeonParticle> spawnRewind(int seed) {
    final rng = math.Random(seed + 55);
    return List.generate(5, (i) => NeonParticle(
      angle        : math.pi + math.pi * 0.4 * (i / 5) - 0.3 + (rng.nextDouble() - 0.5) * 0.45,
      speed        : 0.65 + rng.nextDouble() * 0.35,
      size         : 3.0 + rng.nextDouble() * 3.5,
      color        : rng.nextBool() ? AppColors.gold : AppColors.amberGlow,
      rotationSpeed: (rng.nextDouble() - 0.5) * 2.5,
      drag         : 0.9 + rng.nextDouble() * 0.06,
    ));
  }

  static List<NeonParticle> spawnBottleSparkle(int seed) {
    final rng = math.Random(seed + 7);
    return List.generate(12, (i) => NeonParticle(
      angle        : rng.nextDouble() * math.pi * 2,
      speed        : 0.15 + rng.nextDouble() * 0.35,
      size         : 1.5 + rng.nextDouble() * 3.0,
      color        : [AppColors.gold, AppColors.amberGlow, Colors.white,
                      const Color(0xFFFFEEAA)][rng.nextInt(4)],
      rotationSpeed: (rng.nextDouble() - 0.5) * 1.5,
      drag         : 0.93 + rng.nextDouble() * 0.05,
    ));
  }
}

// ── Ambient pulse ────────────────────────────────────────
class AmbientPulse {
  final Color color;
  double progress;
  AmbientPulse(this.color) : progress = 0;
}

// ── Gradient aliases ─────────────────────────────────────
const brandGradient = AppColors.pingGradient;
const LinearGradient brandGradientVert = LinearGradient(
  colors: [Color(0xFFFF00AA), Color(0xFF9D00FF)],
  begin: Alignment.topCenter, end: Alignment.bottomCenter,
);
const cardShadow = <BoxShadow>[];

// ── Flutter theme ────────────────────────────────────────
class AppTheme {
  static ThemeData get dark => ThemeData.dark().copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.cyan, secondary: AppColors.magenta,
      surface: AppColors.surface,
    ),
    textTheme: GoogleFonts.spaceGroteskTextTheme(ThemeData.dark().textTheme).copyWith(
      displayLarge: GoogleFonts.spaceGrotesk(
        fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.t1,
        shadows: neonTextGlow(AppColors.cyan, intensity: 0.4), letterSpacing: -0.3),
      displayMedium: GoogleFonts.spaceGrotesk(
        fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.t1, letterSpacing: 0.1),
      headlineMedium: GoogleFonts.spaceGrotesk(
        fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.t1),
      bodyLarge:  GoogleFonts.spaceGrotesk(fontSize: 15, color: AppColors.t2),
      bodyMedium: GoogleFonts.spaceGrotesk(fontSize: 13, color: AppColors.t2),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: AppColors.glass,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.glassBorder)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.glassBorder)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.cyan, width: 1.5)),
      hintStyle: GoogleFonts.spaceGrotesk(color: AppColors.t3, fontSize: 15),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    ),
    cardTheme: CardTheme(
      color: AppColors.surface, elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
  );
}
