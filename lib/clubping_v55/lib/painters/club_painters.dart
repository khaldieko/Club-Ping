// FILE: lib/painters/club_painters.dart
// ClubPing Background Painters v5.5
//
// Performance contract: shouldRepaint only triggers on actual value changes.
// All sin/cos calls inside paint() are cheap floats — no heap allocation.
// RepaintBoundary is applied in AnimatedClubBackground so the background
// layer never causes the widget tree above it to repaint.
//
// Design contract: Nothing is symmetric. Every laser has its own irrational
// sweep speed. Haze orbs travel at different rates. Crowd pulses independently.
// Film grain reseeds every ~16ms so it's genuinely random, never looping.

import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

// ══ RIPPLE DATA ════════════════════════════════════════════
class _Ripple {
  final Offset center;
  double progress;
  final int seed;
  _Ripple(this.center, this.seed) : progress = 0;
}

// ══ AMBIENT PULSE DATA ════════════════════════════════════
class _AmbientPulse {
  double progress;
  final Color color;
  _AmbientPulse(this.color) : progress = 0;
}

// ══ VOID BACKGROUND PAINTER v5.5 ═══════════════════════════
// screenSeed: 0=dancefloor(discover), 1=VIP bar(pings), 2=lounge(profile), 3=entrance(splash)
class VoidBackgroundPainter extends CustomPainter {
  final double t;
  final bool fullScene;
  final List<_Ripple> ripples;
  final List<_AmbientPulse> pulses;
  final int screenSeed;
  // bassIntensity: 0→1, boosted briefly after a tap
  final double bassIntensity;

  // Pre-computed laser configs — done once, not per paint()
  static const _lasersFull = [
    _LaserCfg(0.09, Color(0xFF00F0FF), 0.0,  0.531),
    _LaserCfg(0.23, Color(0xFFFF00AA), 0.83, 0.713),
    _LaserCfg(0.43, Color(0xFF9D00FF), 1.61, 0.447),
    _LaserCfg(0.63, Color(0xFF00F0FF), 2.07, 0.672),
    _LaserCfg(0.79, Color(0xFFFF00AA), 0.38, 0.589),
    _LaserCfg(0.93, Color(0xFF9D00FF), 2.83, 0.481),
  ];
  static const _lasersSubtle = [
    _LaserCfg(0.11, Color(0xFF00F0FF), 0.0,  0.613, 0.21, 0.9),
    _LaserCfg(0.57, Color(0xFFFF00AA), 1.37, 0.432, 0.17, 0.8),
    _LaserCfg(0.89, Color(0xFF9D00FF), 2.64, 0.553, 0.19, 0.85),
  ];

  VoidBackgroundPainter(
    this.t, {
    this.fullScene = false,
    this.ripples = const [],
    this.pulses = const [],
    this.screenSeed = 0,
    this.bassIntensity = 0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final W = size.width, H = size.height;
    final rect = Offset.zero & size;
    // Bass boost: lasers and glows swell when bassIntensity > 0
    final bass = 1.0 + bassIntensity * 0.55;

    // ── 1. Base void gradient
    canvas.drawRect(rect, Paint()
      ..shader = LinearGradient(colors: [
        _screenBgTop(),
        const Color(0xFF04000A),
        const Color(0xFF000008),
      ], begin: Alignment.topCenter, end: Alignment.bottomCenter)
      .createShader(rect));

    // ── 2. Floor glow pools — uneven alphas, bass-reactive
    final g0a = (0.11 + 0.05 * math.sin(t * 0.73 + screenSeed * 1.1)) * bass;
    final g1a = (0.09 + 0.05 * math.sin(t * 0.47 + screenSeed * 0.8 + 1.2)) * bass;
    final g2a = (0.13 + 0.04 * math.sin(t * 0.91 + screenSeed * 1.3 + 2.4)) * bass;
    _floorGlow(canvas, size, W * 0.12, H, _screenFloor0(), g0a);
    _floorGlow(canvas, size, W * 0.51, H, AppColors.violet, g1a);
    _floorGlow(canvas, size, W * 0.87, H, _screenFloor2(), g2a);

    // ── 3. Imperfect Bezier lasers
    final lasers = fullScene ? _lasersFull : _lasersSubtle;
    for (final l in lasers) {
      _laserV55(canvas, size, l, bass);
    }

    // ── 4. Haze orbs — each with its own irrational drift
    final hazeCount = fullScene ? 14 : 7;
    for (int i = 0; i < hazeCount; i++) {
      final seed   = i * 137.508 + 22.3 + screenSeed * 9.1;
      final baseX  = (math.sin(seed) * 0.5 + 0.5) * W;
      final speed  = 0.038 + (i % 7) * 0.0107 + math.sin(i * 3.7) * 0.005;
      final rise   = ((t * speed + i * 0.71) % 1.2);
      final y      = H * (1.1 - rise);
      if (y < -60) continue;
      final drift  = math.sin(t * 0.29 + seed) * 22 + math.sin(t * 0.11 + seed * 1.3) * 9;
      final r      = 53.0 + (i % 5) * 27 + math.sin(i * 2.1) * 8;
      final fade   = rise < 0.1 ? rise / 0.1 : (rise > 1.0 ? 1.0 - (rise - 1.0) / 0.2 : 1.0);
      final alpha  = (fullScene ? 0.085 : 0.042) * fade * bass;
      const hazeColors = [
        AppColors.cyan, AppColors.magenta, AppColors.violet,
        AppColors.cyanWarm, AppColors.magenta,
      ];
      final color = hazeColors[i % hazeColors.length];
      canvas.drawCircle(Offset(baseX + drift, y), r, Paint()
        ..shader = RadialGradient(colors: [color.withOpacity(alpha), color.withOpacity(0)])
            .createShader(Rect.fromCircle(center: Offset(baseX + drift, y), radius: r))
        ..blendMode = BlendMode.screen);
    }

    // ── 5. Mirror ball (fullScene)
    if (fullScene) {
      _mirrorBallFlecks(canvas, size);
      _mirrorBall(canvas, Offset(W * 0.5, H * 0.07), 24);
    }

    // ── 6. Ceiling truss (fullScene)
    if (fullScene) {
      final tp = Paint()
        ..color = Colors.white.withOpacity(0.06)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      canvas.drawLine(const Offset(0, 38), Offset(W, 38), tp);
      for (int i = 0; i < 9; i++) {
        final x = W * i / 8;
        canvas.drawLine(Offset(x, 28), Offset(x + 8, 50),
            tp..color = Colors.white.withOpacity(0.04));
      }
      // Asymmetric extra brace
      canvas.drawLine(Offset(W * 0.27, 22), Offset(W * 0.31, 46),
          tp..color = Colors.white.withOpacity(0.033));
    }

    // ── 7. Crowd silhouettes (almost invisible — you feel them)
    _crowd(canvas, size);

    // ── 8. Tap ripples
    for (final r in ripples) {
      _tapRipple(canvas, r.center, r.progress, r.seed);
    }

    // ── 9. Ambient pulse rings (after successful ping)
    for (final p in pulses) {
      _ambientPulse(canvas, size, p);
    }

    // ── 10. Film grain + slow light-leak
    _filmGrain(canvas, size);

    // ── 11. Vignette
    canvas.drawRect(rect, Paint()
      ..shader = RadialGradient(
        colors: [Colors.transparent, Colors.black.withOpacity(0.74)],
        radius: 0.83,
      ).createShader(rect));

    // ── 12. Scanlines — gap varies by screen
    final gap = 3.0 + screenSeed * 0.25;
    final lp = Paint()..color = Colors.black.withOpacity(0.036)..strokeWidth = 1;
    for (double y = 0; y < H; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(W, y), lp);
    }

    // ── 13. Screen signature detail
    _screenSignature(canvas, size);

    // ── 14. Subwoofer floor line
    final fp = math.sin(t * 7.21) * 0.5 + 0.5;
    final sfAlpha = (0.055 + fp * 0.09) * bass;
    canvas.drawRect(Offset(0, H - 6) & Size(W * 0.82, 6),
      Paint()
        ..shader = LinearGradient(colors: [
          _screenFloor0().withOpacity(sfAlpha * 1.4),
          AppColors.magenta.withOpacity(sfAlpha),
          _screenFloor0().withOpacity(sfAlpha * 0.5),
          Colors.transparent,
        ], stops: const [0, 0.35, 0.7, 1.0]).createShader(Rect.fromLTWH(0, H - 6, W * 0.82, 6))
        ..blendMode = BlendMode.screen);
  }

  // ── Imperfect laser with Bezier curve ──────────────────
  void _laserV55(Canvas canvas, Size size, _LaserCfg l, double bass) {
    final W = size.width, H = size.height;
    final ox = W * l.xFrac, oy = 36.0;

    final sweep = math.sin(t * l.sweepSpeed + l.phase) * 0.57
                + math.sin(t * l.sweepSpeed * 0.373 + l.phase + 0.8) * 0.09;

    final ex = ox + math.sin(sweep) * H * 0.97;
    final ey = H;

    // Organic flicker — rare, unpredictable
    final flkRaw = math.sin(t * 3.73 + l.phase * 2.31);
    final isFlicker = flkRaw > 0.94;
    double fa = (l.alpha) * bass;
    if (isFlicker) {
      fa *= 0.12 + 0.88 * (math.sin(t * 47.3) * 0.5 + 0.5);
    }
    if (fa < 0.018) return;

    // Width varies per beat
    final beamW = l.width * (1.0 + bassIntensity * 0.4);

    // Bezier control point — slight mid-air scatter
    final cpx = (ox + ex) / 2 + math.sin(t * 0.191 + l.phase) * 18;
    final cpy = H * 0.48 + math.cos(t * 0.233 + l.phase) * 12;

    // Build widened beam along Bezier
    const steps = 8;
    final left  = <Offset>[];
    final right = <Offset>[];
    for (int i = 0; i <= steps; i++) {
      final u  = i / steps;
      final bx = _bz(ox, cpx, ex, u);
      final by = _bz(oy, cpy, ey, u);
      final expand = beamW + beamW * 2.5 * u;
      final tx2 = _bz(ox, cpx, ex, (u + 0.01).clamp(0, 1));
      final ty2 = _bz(oy, cpy, ey, (u + 0.01).clamp(0, 1));
      final nx = -(ty2 - by), ny = (tx2 - bx);
      final len = math.sqrt(nx * nx + ny * ny).clamp(0.001, double.infinity);
      left.add(Offset(bx - nx / len * expand, by - ny / len * expand));
      right.add(Offset(bx + nx / len * expand, by + ny / len * expand));
    }
    final path = Path();
    path.moveTo(left.first.dx, left.first.dy);
    for (final p in left.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    for (final p in right.reversed) {
      path.lineTo(p.dx, p.dy);
    }
    path.close();

    canvas.drawPath(path, Paint()
      ..shader = LinearGradient(colors: [
        l.color.withOpacity(fa),
        l.color.withOpacity(fa * 0.28),
        Colors.transparent,
      ], begin: Alignment.topCenter, end: Alignment.bottomCenter)
          .createShader(Rect.fromLTRB(ex - 40, oy, ex + 40, ey))
      ..blendMode = BlendMode.screen);

    // Hot core line
    final core = Path()..moveTo(ox, oy);
    core.quadraticBezierTo(cpx, cpy, ex, ey);
    canvas.drawPath(core, Paint()
      ..color = Colors.white.withOpacity(fa * 0.62)
      ..strokeWidth = beamW * 0.42
      ..style = PaintingStyle.stroke
      ..blendMode = BlendMode.screen
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, beamW * 0.75));

    // Ceiling mount glow
    canvas.drawCircle(Offset(ox, oy), 4,
      Paint()..color = l.color.withOpacity(fa * 0.9)
             ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));

    // Glitch horizontal artifact (rare)
    if (isFlicker && math.sin(t * 73.1 + l.phase) > 0.68) {
      final glY = oy + (ey - oy) * (0.3 + math.sin(t * 11.3) * 0.2);
      canvas.drawLine(Offset(left[2].dx - 5, glY), Offset(right[2].dx + 5, glY),
        Paint()..color = l.color.withOpacity(0.38)
               ..strokeWidth = 1.1
               ..blendMode = BlendMode.screen);
    }
  }

  double _bz(double a, double b, double c, double t) =>
      (1 - t) * (1 - t) * a + 2 * (1 - t) * t * b + t * t * c;

  // ── Crowd silhouettes ───────────────────────────────────
  void _crowd(Canvas canvas, Size size) {
    final W = size.width, H = size.height;
    // Fixed seed per screenSeed so each screen has different crowd layout
    final rng = math.Random(screenSeed * 7 + 3);
    for (int i = 0; i < 18; i++) {
      final seed   = i * 53.7 + screenSeed * 11.1;
      final baseX  = W * (i / 18) + rng.nextDouble() * (W / 18) * 0.7;
      final bpm    = 0.9 + rng.nextDouble() * 0.8;
      final phase  = rng.nextDouble() * math.pi * 2;
      final bob    = math.sin(t * bpm + phase) * 4;
      final headY  = H - 22 - bob;
      final headR  = 4.5 + rng.nextDouble() * 2.5;
      final alpha  = (0.04 + math.sin(t * 0.3 + seed) * 0.02).clamp(0.02, 0.08);
      canvas.drawCircle(Offset(baseX, headY), headR,
          Paint()..color = Colors.white.withOpacity(alpha));
      if (math.sin(seed + t * 0.4) > 0.2) {
        final armAng = math.sin(t * bpm * 0.7 + phase) * 0.4;
        canvas.drawLine(
          Offset(baseX, headY + headR + 3),
          Offset(baseX + math.cos(armAng) * 10, headY + headR + 3 - math.sin(armAng).abs() * 12),
          Paint()..color = Colors.white.withOpacity(alpha * 0.7)..strokeWidth = 1.1);
      }
    }
  }

  // ── Tap ripple ──────────────────────────────────────────
  void _tapRipple(Canvas canvas, Offset center, double progress, int seed) {
    final eased = Curves.easeOutQuart.transform(progress.clamp(0, 1));
    final rng   = math.Random(seed);
    const colors = [AppColors.cyan, AppColors.magenta, AppColors.violet, AppColors.gold, Colors.white];
    for (int i = 0; i < 14; i++) {
      final angle = (i / 14) * math.pi * 2 + rng.nextDouble() * 0.7;
      final dist  = eased * (80 + rng.nextDouble() * 60);
      final sz    = ((3.5 + rng.nextDouble() * 4.5) * (1 - eased)).clamp(0.2, 12.0);
      final alpha = (1 - eased) * 0.85;
      canvas.drawCircle(
        Offset(center.dx + math.cos(angle) * dist, center.dy + math.sin(angle) * dist),
        sz,
        Paint()
          ..color = colors[i % colors.length].withOpacity(alpha)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sz * 0.6)
          ..blendMode = BlendMode.screen);
    }
    canvas.drawCircle(center, eased * 110,
      Paint()
        ..color = AppColors.cyan.withOpacity((1 - eased) * 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 * (1 - eased)
        ..blendMode = BlendMode.screen);
  }

  // ── Ambient pulse (post-ping screen glow) ──────────────
  void _ambientPulse(Canvas canvas, Size size, _AmbientPulse p) {
    final eased = Curves.easeOutExpo.transform(p.progress.clamp(0, 1));
    final alpha = (1 - eased) * 0.18;
    canvas.drawRect(Offset.zero & size,
      Paint()
        ..color = p.color.withOpacity(alpha)
        ..blendMode = BlendMode.screen);
    // Two expanding rings
    for (final r in [0.4, 0.7]) {
      final radius = eased * size.width * r;
      canvas.drawCircle(Offset(size.width / 2, size.height / 2), radius,
        Paint()
          ..color = p.color.withOpacity((1 - eased) * 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - eased)
          ..blendMode = BlendMode.screen);
    }
  }

  // ── Film grain + light-leak ─────────────────────────────
  void _filmGrain(Canvas canvas, Size size) {
    final W = size.width, H = size.height;
    // Light-leak: a slow drifting oval, warm in VIP bar, cool elsewhere
    final lx  = W * 0.84 + math.sin(t * 0.071) * W * 0.08;
    final ly  = H * 0.11 + math.cos(t * 0.053) * H * 0.06;
    final lAlpha = 0.023 + math.sin(t * 0.113) * 0.009;
    final lColor = screenSeed == 1 ? AppColors.amberGlow : AppColors.violetDeep;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(lx, ly), width: W * 0.54, height: H * 0.21),
      Paint()
        ..shader = RadialGradient(colors: [lColor.withOpacity(lAlpha), Colors.transparent])
            .createShader(Rect.fromCenter(
              center: Offset(lx, ly), width: W * 0.54, height: H * 0.21))
        ..blendMode = BlendMode.screen);

    // Grain: reseed per-frame for genuine randomness — no visible loop
    final grainRng = math.Random((t * 12).toInt() ^ 0xA3B7C9);
    final gp = Paint()..blendMode = BlendMode.screen;
    for (int i = 0; i < 80; i++) {
      final gx  = grainRng.nextDouble() * W;
      final gy  = grainRng.nextDouble() * H;
      final ga  = grainRng.nextDouble() * 0.052;
      gp.color = grainRng.nextBool()
          ? Colors.white.withOpacity(ga)
          : AppColors.violet.withOpacity(ga * 0.5);
      canvas.drawCircle(Offset(gx, gy), 0.65, gp);
    }
  }

  // ── Mirror ball flecks ──────────────────────────────────
  void _mirrorBallFlecks(Canvas canvas, Size size) {
    final W = size.width, H = size.height;
    final rng = math.Random(42 + screenSeed);
    for (int i = 0; i < 36; i++) {
      final angle = (i / 36) * math.pi * 2 + t * (0.17 + rng.nextDouble() * 0.04);
      final dist  = 115 + rng.nextDouble() * 195;
      final fx    = W * 0.5 + math.cos(angle) * dist;
      final fy    = H * 0.27 + math.sin(angle) * dist * 0.38;
      final pulse = math.sin(t * (1.7 + rng.nextDouble() * 0.4) + i * 0.57);
      final a     = (0.14 + 0.13 * pulse).clamp(0.01, 0.42);
      final sz    = 2.2 + rng.nextDouble() * 3.8;
      const fc    = [AppColors.cyan, AppColors.magenta, AppColors.gold, Colors.white, AppColors.violet];
      canvas.drawCircle(Offset(fx, fy), sz,
        Paint()..color = fc[i % fc.length].withOpacity(a)
               ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8));
    }
  }

  void _mirrorBall(Canvas canvas, Offset center, double r) {
    canvas.drawCircle(center, r + 4,
      Paint()..color = Colors.black.withOpacity(0.5)
             ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    const tc = [AppColors.cyan, AppColors.magenta, AppColors.gold, Colors.white70];
    for (int row = 0; row < 7; row++) {
      for (int col = 0; col < 12; col++) {
        final phi   = (row / 6) * math.pi;
        final theta = (col / 12) * math.pi * 2 + t * 0.31;
        final sx    = center.dx + r * math.sin(phi) * math.cos(theta);
        final sy    = center.dy + r * math.cos(phi) * 0.62;
        final sz    = math.sin(phi) * math.sin(theta);
        if (sz < 0) continue;
        canvas.drawRect(
          Rect.fromCenter(center: Offset(sx, sy), width: 3.5, height: 2.1),
          Paint()..color = tc[(row * 3 + col) % tc.length].withOpacity((0.28 + 0.72 * sz) * 0.9)
                 ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1));
      }
    }
    canvas.drawLine(Offset(center.dx, 0), center,
      Paint()..color = Colors.white.withOpacity(0.11)..strokeWidth = 0.8);
  }

  void _floorGlow(Canvas canvas, Size size, double x, double y, Color color, double alpha) {
    final r = size.width * 0.72;
    canvas.drawRect(
      Rect.fromCenter(center: Offset(x, y), width: r * 2, height: r),
      Paint()
        ..shader = RadialGradient(colors: [color.withOpacity(alpha), Colors.transparent])
            .createShader(Rect.fromCircle(center: Offset(x, y), radius: r))
        ..blendMode = BlendMode.screen);
  }

  // ── Per-screen signature micro-detail ──────────────────
  void _screenSignature(Canvas canvas, Size size) {
    final W = size.width, H = size.height;
    switch (screenSeed) {
      case 0: // Dancefloor — laser grid fragment on the ceiling
        final lp = Paint()
          ..color = Colors.white.withOpacity(0.022 + 0.012 * math.sin(t * 0.37))
          ..strokeWidth = 0.5;
        for (int i = 0; i < 6; i++) {
          final x = W * (i + 0.5) / 6;
          canvas.drawLine(Offset(x, 0), Offset(x, 36), lp);
        }
        break;
      case 1: // VIP bar — warm amber haze from top-right corner (bottle service glow)
        final bx = W * 0.88, by = H * 0.06;
        final bg = canvas.saveLayer(null, Paint());
        canvas.drawOval(
          Rect.fromCenter(center: Offset(bx, by), width: W * 0.6, height: H * 0.3),
          Paint()
            ..shader = RadialGradient(colors: [
              AppColors.amberGlow.withOpacity(0.07 + 0.03 * math.sin(t * 0.61)),
              Colors.transparent
            ]).createShader(
                Rect.fromCenter(center: Offset(bx, by), width: W * 0.6, height: H * 0.3))
            ..blendMode = BlendMode.screen);
        canvas.restore();
        break;
      case 2: // Lounge — ultra-faint cyan-teal fog hugging mid-screen
        final ly2 = H * 0.45;
        canvas.drawRect(
          Rect.fromLTWH(0, ly2, W, H * 0.12),
          Paint()
            ..shader = LinearGradient(colors: [
              Colors.transparent,
              AppColors.cyan.withOpacity(0.025 + 0.015 * math.sin(t * 0.29)),
              Colors.transparent,
            ], stops: const [0, 0.5, 1])
                .createShader(Rect.fromLTWH(0, ly2, W, H * 0.12))
            ..blendMode = BlendMode.screen);
        break;
      case 3: // Entrance — velvet rope flicker particles along bottom-left
        final rng2 = math.Random((t * 8).toInt() ^ 0x3F7A);
        final rp = Paint()..blendMode = BlendMode.screen;
        for (int i = 0; i < 6; i++) {
          final rx = rng2.nextDouble() * W * 0.25;
          final ry = H * 0.82 + rng2.nextDouble() * H * 0.12;
          final ra = 0.08 + rng2.nextDouble() * 0.12;
          rp.color = AppColors.gold.withOpacity(ra);
          canvas.drawCircle(Offset(rx, ry), 1.2 + rng2.nextDouble() * 1.8, rp);
        }
        break;
    }
  }

  // ── Screen personality colors ───────────────────────────
  Color _screenBgTop() {
    switch (screenSeed) {
      case 1: return const Color(0xFF0C0608); // warm dark for VIP bar
      case 2: return const Color(0xFF020812); // cool deep for lounge
      case 3: return const Color(0xFF06001A); // electric entrance
      default: return const Color(0xFF0A0016); // dancefloor violet
    }
  }
  Color _screenFloor0() {
    switch (screenSeed) {
      case 1: return AppColors.amberGlow;
      case 2: return AppColors.cyanWarm;
      case 3: return AppColors.violet;
      default: return AppColors.magenta;
    }
  }
  Color _screenFloor2() {
    switch (screenSeed) {
      case 1: return AppColors.gold;
      case 2: return AppColors.cyan;
      default: return AppColors.cyan;
    }
  }

  @override
  bool shouldRepaint(VoidBackgroundPainter old) =>
      old.t != t ||
      old.fullScene != fullScene ||
      old.ripples.length != ripples.length ||
      old.pulses.length != pulses.length ||
      old.screenSeed != screenSeed ||
      old.bassIntensity != bassIntensity;
}

// ── Immutable laser config ──────────────────────────────
class _LaserCfg {
  final double xFrac, phase, sweepSpeed, alpha, width;
  final Color color;
  const _LaserCfg(this.xFrac, this.color, this.phase, this.sweepSpeed,
      [this.alpha = 0.53, this.width = 1.5]);
}

// ══ ANIMATED CLUB BACKGROUND v5.5 ═════════════════════════
// Wrapped in RepaintBoundary so repaints never bubble up.
// Exposes addRipple() and triggerPulse() for child screens.
class AnimatedClubBackground extends StatefulWidget {
  final Widget child;
  final bool showFullScene;
  final int screenSeed;

  const AnimatedClubBackground({
    super.key,
    required this.child,
    this.showFullScene = false,
    this.screenSeed = 0,
  });

  @override
  State<AnimatedClubBackground> createState() => AnimatedClubBackgroundState();
}

class AnimatedClubBackgroundState extends State<AnimatedClubBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final List<_Ripple> _ripples = [];
  final List<_AmbientPulse> _pulses = [];
  double _bassIntensity = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 120))
      ..repeat();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  void addRipple(Offset pos) {
    final r = _Ripple(pos, DateTime.now().millisecondsSinceEpoch);
    setState(() {
      _ripples.add(r);
      _bassIntensity = 1.0;
    });
    _tickRipple(r);
    _decayBass();
  }

  void triggerPulse(Color color) {
    final p = _AmbientPulse(color);
    setState(() => _pulses.add(p));
    _tickPulse(p);
  }

  void _tickRipple(_Ripple r) {
    if (!mounted) return;
    const step = 1 / 45; // ~700ms at 60fps
    setState(() => r.progress = (r.progress + step).clamp(0, 1));
    if (r.progress < 1) {
      Future.delayed(const Duration(milliseconds: 16), () => _tickRipple(r));
    } else {
      setState(() => _ripples.remove(r));
    }
  }

  void _tickPulse(_AmbientPulse p) {
    if (!mounted) return;
    setState(() => p.progress = (p.progress + 1 / 55).clamp(0, 1));
    if (p.progress < 1) {
      Future.delayed(const Duration(milliseconds: 16), () => _tickPulse(p));
    } else {
      setState(() => _pulses.remove(p));
    }
  }

  void _decayBass() {
    Future.delayed(const Duration(milliseconds: 80), () {
      if (!mounted) return;
      setState(() => _bassIntensity = (_bassIntensity - 0.15).clamp(0, 1));
      if (_bassIntensity > 0) _decayBass();
    });
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) => CustomPaint(
          painter: VoidBackgroundPainter(
            _ctrl.value * 120,
            fullScene: widget.showFullScene,
            ripples: List.unmodifiable(_ripples),
            pulses: List.unmodifiable(_pulses),
            screenSeed: widget.screenSeed,
            bassIntensity: _bassIntensity,
          ),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
