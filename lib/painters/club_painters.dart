import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

// ─────────────────────────────────────────────────────────
//  CLUB PAINTERS v3
//  All custom painters + particle system for ClubPing.
//  Fixed from v2: removed dead loop, self-contained scene.
// ─────────────────────────────────────────────────────────

// ══════════════════════════════════════════════════════════
//  ANIMATED BACKGROUND WIDGET
//  Drop this into any screen for the full club scene.
// ══════════════════════════════════════════════════════════
class AnimatedClubBackground extends StatefulWidget {
  final Widget child;
  final bool showFullScene; // true=splash scene, false=subtle inner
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
  late ClubParticleSystem _particles;
  double _t = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 100))
      ..repeat();
    // Particles sized for phone screen
    _particles = ClubParticleSystem(390, 780);
  }

  void triggerPulse(Color color) {
    // No-op: AnimatedBuilder handles repaints automatically
  }

  void addRipple(Offset position) {
    // No-op: AnimatedBuilder handles repaints automatically
  }

  /// Pause / resume the background animation during card swipes to free GPU.
  void setDragging(bool dragging) {
    if (dragging) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      // Animated background — only the painter rebuilds each frame, not the child
      Positioned.fill(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            _t += 0.016;
            _particles.tick(_t);
            return CustomPaint(
              painter: widget.showFullScene
                  ? FullClubScenePainter(_t, _particles)
                  : SubtleBgPainter(_t, _particles),
            );
          },
        ),
      ),
      // Child content on top — NOT rebuilt on every animation frame
      widget.child,
    ]);
  }
}

// ══════════════════════════════════════════════════════════
//  FULL CLUB SCENE PAINTER (splash screen)
// ══════════════════════════════════════════════════════════
class FullClubScenePainter extends CustomPainter {
  final double t;
  final ClubParticleSystem ps;
  FullClubScenePainter(this.t, this.ps);

  // PAR wash lights
  static const _pars = [
    _ParDef(0.06, [168,85,247], 0.0048, 0.38, 0.0, 0.30),
    _ParDef(0.20, [236,72,153], 0.0041, 0.44, 1.4, 0.26),
    _ParDef(0.36, [255,45,155], 0.0063, 0.33, 2.7, 0.28),
    _ParDef(0.52, [124,58,237], 0.0055, 0.48, 0.8, 0.24),
    _ParDef(0.68, [192,80,255], 0.0046, 0.42, 2.1, 0.26),
    _ParDef(0.84, [255,50,200], 0.0040, 0.44, 3.4, 0.24),
    _ParDef(0.97, [140,28,255], 0.0058, 0.29, 1.6, 0.22),
  ];

  // Laser beams
  static const _lasers = [
    _LaserDef(0.08, [180,70,255], 0.0095, 0.80, 0.0),
    _LaserDef(0.24, [255,38,175], 0.0072, 0.92, 1.8),
    _LaserDef(0.42, [34,211,238], 0.0108, 0.70, 3.3),
    _LaserDef(0.60, [192,65,255], 0.0081, 0.84, 2.6),
    _LaserDef(0.77, [255,48,210], 0.0097, 0.76, 0.9),
    _LaserDef(0.92, [100,80,255], 0.0064, 0.64, 2.0),
  ];

  // Floor glow positions [xRatio, r, g, b]
  static const _floorGlows = [
    [0.16, 168.0, 85.0, 247.0],
    [0.50, 236.0, 72.0, 153.0],
    [0.82, 124.0, 58.0, 237.0],
  ];

  @override
  void paint(Canvas c, Size s) {
    final W = s.width, H = s.height;

    // ── Background gradient — top matches launch image #1A0B32 exactly
    c.drawRect(Rect.fromLTWH(0,0,W,H), Paint()..color = const Color(0xFF1A0B32));
    c.drawRect(Rect.fromLTWH(0,0,W,H), Paint()..shader = const LinearGradient(
      colors: [Color(0xFF1A0B32), Color(0xFF120528), Color(0xFF080214), Color(0xFF030008)],
      stops: [0.0, 0.45, 0.78, 1.0],
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
    ).createShader(Rect.fromLTWH(0,0,W,H)));

    // ── Haze particles
    for (final h in ps.hazeParticles) {
      if (h.alpha < 0.005) continue;
      final g = RadialGradient(colors: [
        Color.fromRGBO(h.r, h.g, h.b, h.alpha),
        const Color(0x00000000),
      ]).createShader(Rect.fromCircle(center: Offset(h.x, h.y), radius: h.radius));
      c.drawCircle(Offset(h.x, h.y), h.radius, Paint()..shader = g);
    }

    // ── PAR wash cones
    for (final p in _pars) {
      _drawParCone(c, W, H, p);
    }

    // ── Laser beams
    for (final l in _lasers) {
      _drawLaser(c, W, H, l);
    }

    // ── Floor glow
    for (int i = 0; i < _floorGlows.length; i++) {
      final xr  = _floorGlows[i][0];
      final r   = _floorGlows[i][1].toInt();
      final g   = _floorGlows[i][2].toInt();
      final b   = _floorGlows[i][3].toInt();
      final pulse = 0.14 + 0.055 * math.sin(t * 0.007 + i * 2.2);
      c.drawRect(
        Rect.fromLTWH(0, H - W * 0.52, W, W * 0.52),
        Paint()..shader = RadialGradient(colors: [
          Color.fromRGBO(r, g, b, pulse),
          const Color(0x00000000),
        ]).createShader(Rect.fromCircle(center: Offset(xr * W, H), radius: W * 0.52)),
      );
    }

    // ── Mirror ball
    _drawMirrorBall(c, W);

    // ── Mirror ball flecks
    for (final f in ps.flecks) {
      if (f.alpha < 0.02) continue;
      c.drawCircle(
        Offset(f.x, f.y), f.radius,
        Paint()
          ..color = Color.fromRGBO(f.r, f.g, f.b, f.alpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }

    // ── Ceiling truss
    c.drawRect(Rect.fromLTWH(0,0,W,14), Paint()..color = const Color(0xF7060010));
    c.drawLine(const Offset(0,14), Offset(W,14), Paint()
      ..color = const Color(0x70643296)..strokeWidth = 1.2..style = PaintingStyle.stroke);
    for (int i = 0; i < 8; i++) {
      c.drawCircle(Offset((i+0.5)/8*W, 14), 3.0,
          Paint()..color = AppColors.primary.withValues(alpha: 0.38));
    }

    // ── Vignette
    c.drawRect(Rect.fromLTWH(0,0,W,H), Paint()..shader = RadialGradient(
      colors: [Colors.transparent, Colors.black.withValues(alpha: 0.72)],
      stops: const [0.1, 1.0],
    ).createShader(Rect.fromCircle(center: Offset(W/2, H/2), radius: H * 0.88)));
  }

  void _drawParCone(Canvas c, double W, double H, _ParDef p) {
    final mx  = p.xr * W;
    final ang = math.sin(t * p.spd + p.ph) * p.amp;
    final len = H * 0.9;
    final ex  = mx + math.sin(ang) * len;
    final ey  = math.cos(ang) * len;
    const hw  = 0.09;
    final e1x = mx + math.sin(ang - hw) * len;
    final e1y = math.cos(ang - hw) * len;
    final e2x = mx + math.sin(ang + hw) * len;
    final e2y = math.cos(ang + hw) * len;
    final fk  = 0.88 + 0.12 * math.sin(t * 0.17 + p.ph * 2);
    final a   = p.al * fk;

    // Cone fill
    final path = Path()..moveTo(mx, 0)..lineTo(e1x, e1y)..lineTo(e2x, e2y)..close();
    c.drawPath(path, Paint()..shader = RadialGradient(colors: [
      Color.fromRGBO(p.col[0], p.col[1], p.col[2], a * 1.4),
      Color.fromRGBO(p.col[0], p.col[1], p.col[2], a * 0.85),
      Color.fromRGBO(p.col[0], p.col[1], p.col[2], a * 0.3),
      Color.fromRGBO(p.col[0], p.col[1], p.col[2], 0.0),
    ], stops: const [0.0, 0.3, 0.65, 1.0]).createShader(
        Rect.fromCircle(center: Offset(mx, 0), radius: len)));

    // Beam center line with glow
    c.drawLine(Offset(mx, 0), Offset(ex, ey), Paint()
      ..shader = LinearGradient(colors: [
        Color.fromRGBO(p.col[0], p.col[1], p.col[2], a * 1.1),
        Color.fromRGBO(p.col[0], p.col[1], p.col[2], a * 0.42),
        Color.fromRGBO(p.col[0], p.col[1], p.col[2], 0.0),
      ]).createShader(Rect.fromPoints(Offset(mx, 0), Offset(ex, ey)))
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));

    // Floor spot
    final sr = 18 + math.sin(ang).abs() * 14;
    c.drawOval(
      Rect.fromCenter(center: Offset(ex, ey), width: sr * 2, height: sr * 0.7),
      Paint()..shader = RadialGradient(colors: [
        Color.fromRGBO(p.col[0], p.col[1], p.col[2], a * 0.88),
        Color.fromRGBO(p.col[0], p.col[1], p.col[2], 0.0),
      ]).createShader(Rect.fromCircle(center: Offset(ex, ey), radius: sr)),
    );
  }

  void _drawLaser(Canvas c, double W, double H, _LaserDef l) {
    final mx  = l.xr * W;
    final ang = math.sin(t * l.spd + l.ph) * l.amp;
    final len = H * 0.98;
    final ex  = mx + math.sin(ang) * len;
    final ey  = math.cos(ang) * len;
    final fk  = 0.75 + 0.25 * math.sin(t * 0.21 + l.ph);

    // Glow halo
    c.drawLine(Offset(mx, 0), Offset(ex, ey), Paint()
      ..shader = LinearGradient(colors: [
        Color.fromRGBO(l.col[0], l.col[1], l.col[2], 0.88 * fk),
        Color.fromRGBO(l.col[0], l.col[1], l.col[2], 0.55 * fk),
        Color.fromRGBO(l.col[0], l.col[1], l.col[2], 0.22 * fk),
        Color.fromRGBO(l.col[0], l.col[1], l.col[2], 0.0),
      ], stops: const [0.0, 0.3, 0.68, 1.0]).createShader(
          Rect.fromPoints(Offset(mx, 0), Offset(ex, ey)))
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));

    // Bright core
    c.drawLine(Offset(mx, 0), Offset(ex, ey), Paint()
      ..color = Color.fromRGBO(255, 255, 255, 0.55 * fk)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke);
  }

  void _drawMirrorBall(Canvas c, double W) {
    const bx = 195.0, by = 58.0, br = 28.0;

    // Hanging wire
    c.drawLine(const Offset(bx, 0), const Offset(bx, by - br), Paint()
      ..color = Colors.white.withValues(alpha: 0.32)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke);

    // Ambient glow
    c.drawCircle(const Offset(bx, by), br * 4.2, Paint()
      ..shader = RadialGradient(colors: [
        Colors.white.withValues(alpha: 0.055),
        Colors.transparent,
      ]).createShader(Rect.fromCircle(center: const Offset(bx, by), radius: br * 4.2)));

    // Tiles
    for (int row = 0; row < 9; row++) {
      for (int col = 0; col < 14; col++) {
        final phi   = (row / 8) * math.pi;
        final theta = (col / 14) * math.pi * 2 + t * 0.35;
        final sx    = br * math.sin(phi) * math.cos(theta);
        final sy    = br * math.cos(phi);
        final sz    = br * math.sin(phi) * math.sin(theta);
        if (sz <= -8) continue;
        final bright    = 0.22 + 0.78 * ((sz + br) / (2 * br));
        final tileSize  = math.max(1.6, (sz + br) / br * 4.0);
        final hue       = ((col / 14) * 55 + 268) % 360;
        final lightness = (0.52 + bright * 0.45).clamp(0.0, 1.0);
        final tileColor = HSLColor.fromAHSL(bright * 0.75, hue, 0.7, lightness).toColor();
        c.save();
        c.translate(bx + sx, by + sy);
        c.rotate(theta + t * 0.35);
        c.drawRect(
          Rect.fromCenter(center: Offset.zero, width: tileSize, height: tileSize * 0.5),
          Paint()..color = tileColor..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
        );
        c.restore();
      }
    }

    // Specular rim
    c.drawCircle(const Offset(bx, by), br, Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.35),
        colors: [Colors.white.withValues(alpha: 0.32), Colors.transparent],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: const Offset(bx, by), radius: br)));
  }

  @override
  bool shouldRepaint(FullClubScenePainter old) => true;
}

// ══════════════════════════════════════════════════════════
//  SUBTLE BACKGROUND PAINTER (inner screens)
//  Just floating sparkles + soft neon blobs
// ══════════════════════════════════════════════════════════
class SubtleBgPainter extends CustomPainter {
  final double t;
  final ClubParticleSystem ps;
  SubtleBgPainter(this.t, this.ps);

  static const _innerLasers = [
    _LaserDef(0.06, [123, 97, 255], 0.0038, 0.5, 0.0),
    _LaserDef(0.55, [255, 61, 129], 0.0045, 0.6, 2.2),
    _LaserDef(0.92, [100, 60, 220], 0.0032, 0.4, 1.1),
  ];

  @override
  void paint(Canvas c, Size s) {
    final W = s.width, H = s.height;

    // Dark gradient bg
    c.drawRect(Rect.fromLTWH(0,0,W,H), Paint()..shader = const LinearGradient(
      colors: [Color(0xFF0B0015), Color(0xFF110020), Color(0xFF0B0015)],
      stops: [0.0, 0.5, 1.0],
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
    ).createShader(Rect.fromLTWH(0,0,W,H)));

    // Soft ambient neon blobs — boosted 3× for real-device visibility
    for (int i = 0; i < 3; i++) {
      final blobX = [0.15, 0.7, 0.45][i] * W;
      final blobY = [0.1, 0.15, 0.55][i] * H;
      final blobR = [220.0, 200.0, 185.0][i];
      final pulse = 0.10 + 0.035 * math.sin(t * 0.3 + i * 1.8);
      final colors = [AppColors.primary, AppColors.secondary, AppColors.cyan];
      c.drawCircle(Offset(blobX, blobY), blobR, Paint()
        ..shader = RadialGradient(colors: [
          colors[i].withValues(alpha: pulse),
          Colors.transparent,
        ]).createShader(Rect.fromCircle(center: Offset(blobX, blobY), radius: blobR))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40));
    }

    // Extra deep violet blob center-bottom for depth
    final vPulse = 0.08 + 0.02 * math.sin(t * 0.22 + 1.5);
    c.drawCircle(Offset(W * 0.5, H * 0.75), 170, Paint()
      ..shader = RadialGradient(colors: [
        AppColors.violet.withValues(alpha: vPulse), Colors.transparent,
      ]).createShader(Rect.fromCircle(center: Offset(W * 0.5, H * 0.75), radius: 170))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 50));

    // Boosted laser beams
    for (final l in _innerLasers) {
      final mx  = l.xr * W;
      final ang = math.sin(t * l.spd + l.ph) * l.amp;
      final len = H * 0.92;
      final ex  = mx + math.sin(ang) * len;
      final ey  = math.cos(ang) * len;
      final fk  = 0.55 + 0.3 * math.sin(t * 0.18 + l.ph);
      // Glow halo
      c.drawLine(Offset(mx, 0), Offset(ex, ey), Paint()
        ..shader = LinearGradient(colors: [
          Color.fromRGBO(l.col[0], l.col[1], l.col[2], 0.32 * fk),
          Color.fromRGBO(l.col[0], l.col[1], l.col[2], 0.18 * fk),
          Color.fromRGBO(l.col[0], l.col[1], l.col[2], 0.0),
        ]).createShader(Rect.fromPoints(Offset(mx, 0), Offset(ex, ey)))
        ..strokeWidth = 3.5
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      // Bright core
      c.drawLine(Offset(mx, 0), Offset(ex, ey), Paint()
        ..color = Color.fromRGBO(255, 255, 255, 0.22 * fk)
        ..strokeWidth = 0.8
        ..style = PaintingStyle.stroke);
    }

    // Sparkle particles
    for (final sp in ps.sparkles) {
      if (sp.alpha < 0.01) continue;
      final paint = Paint()
        ..color = Color.fromRGBO(sp.r, sp.g, sp.b, sp.alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
      c.drawCircle(Offset(sp.x, sp.y), sp.radius, paint);
    }

    // Film grain — fine noise overlay for analog texture
    final rng = math.Random(t.toInt() % 120);
    final grainPaint = Paint()..color = Colors.white.withValues(alpha: 0.018);
    for (int i = 0; i < 160; i++) {
      c.drawCircle(
        Offset(rng.nextDouble() * W, rng.nextDouble() * H),
        rng.nextDouble() * 0.9,
        grainPaint,
      );
    }

    // Light leak — top-left warm amber sweep
    final leakAlpha = 0.04 + 0.015 * math.sin(t * 0.11);
    c.drawRect(Rect.fromLTWH(0, 0, W, H), Paint()
      ..shader = RadialGradient(
        center: const Alignment(-1.0, -1.0),
        colors: [
          const Color(0xFFFF8C00).withValues(alpha: leakAlpha),
          Colors.transparent,
        ],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, W, H)));
  }

  @override
  bool shouldRepaint(SubtleBgPainter old) => true;
}

// ══════════════════════════════════════════════════════════
//  PARTICLE SYSTEM
// ══════════════════════════════════════════════════════════
class ClubParticleSystem {
  final double W, H;
  final _rng = math.Random();

  late List<HazeParticle> hazeParticles;
  late List<FleckParticle> flecks;
  late List<SparkleParticle> sparkles;

  ClubParticleSystem(this.W, this.H) {
    _init();
  }

  void _init() {
    // Haze clouds for full scene
    final hazeColors = [[168,85,247],[192,50,255],[124,58,237]];
    hazeParticles = List.generate(16, (_) {
      final col = hazeColors[_rng.nextInt(hazeColors.length)];
      return HazeParticle(
        x: _rng.nextDouble() * W,
        y: 280 + _rng.nextDouble() * 380,
        radius: 90 + _rng.nextDouble() * 150,
        vx: (_rng.nextDouble() - 0.5) * 0.2,
        vy: -0.06 - _rng.nextDouble() * 0.06,
        targetAlpha: 0.07 + _rng.nextDouble() * 0.06,
        maxLife: 500 + _rng.nextDouble() * 380,
        r: col[0], g: col[1], b: col[2],
      );
    });

    // Mirror ball flecks
    final fleckColors = [[255,255,255],[225,180,255],[170,110,255],[195,230,255]];
    flecks = List.generate(60, (_) {
      final col = fleckColors[_rng.nextInt(fleckColors.length)];
      return FleckParticle(
        ang: _rng.nextDouble() * math.pi * 2,
        d: 25 + _rng.nextDouble() * math.min(W, H) * 0.52,
        spd: 0.0052 + _rng.nextDouble() * 0.0098,
        radius: 1.8 + _rng.nextDouble() * 3.5,
        maxAlpha: 0.65 + _rng.nextDouble() * 0.35,
        r: col[0], g: col[1], b: col[2],
        life: _rng.nextDouble() * 60,
        maxLife: 25 + _rng.nextDouble() * 70,
        W: W, H: H,
      );
    });

    // Inner screen sparkles
    final sparkColors = [[123,97,255],[255,61,129],[0,229,255],[200,160,255]];
    sparkles = List.generate(65, (_) {
      final col = sparkColors[_rng.nextInt(sparkColors.length)];
      return SparkleParticle(
        x: _rng.nextDouble() * W,
        y: _rng.nextDouble() * H,
        radius: 1.0 + _rng.nextDouble() * 2.5,
        vx: (_rng.nextDouble() - 0.5) * 0.5,
        vy: -0.3 - _rng.nextDouble() * 0.4,
        maxAlpha: 0.45 + _rng.nextDouble() * 0.55,
        maxLife: 120 + _rng.nextDouble() * 200,
        r: col[0], g: col[1], b: col[2],
        W: W, H: H, rng: _rng,
      );
    });
  }

  void tick(double t) {
    for (final h in hazeParticles) {
      h.x += h.vx; h.y += h.vy; h.life++;
      final p = h.life / h.maxLife;
      h.alpha = p < 0.2 ? h.targetAlpha * (p / 0.2)
              : p > 0.76 ? h.targetAlpha * (1 - (p - 0.76) / 0.24)
              : h.targetAlpha;
      if (h.life >= h.maxLife || h.y < -h.radius) {
        h.x = _rng.nextDouble() * W; h.y = H + h.radius; h.life = 0;
      }
    }
    for (final f in flecks) {
      f.life++;
      final p = f.life / f.maxLife;
      f.alpha = p < 0.35 ? f.maxAlpha * (p / 0.35)
              : p > 0.7  ? f.maxAlpha * (1 - (p - 0.7) / 0.3)
              : f.maxAlpha;
      if (f.life >= f.maxLife) {
        f.life = 0;
        f.ang = _rng.nextDouble() * math.pi * 2;
        f.d = 25 + _rng.nextDouble() * math.min(W, H) * 0.48;
      }
      final a = f.ang + t * f.spd;
      f.x = W * 0.5 + math.cos(a) * f.d;
      f.y = H * 0.3 + math.sin(a) * f.d * 0.44;
    }
    for (final sp in sparkles) {
      sp.x += sp.vx; sp.y += sp.vy; sp.life++;
      final p = sp.life / sp.maxLife;
      sp.alpha = p < 0.15 ? sp.maxAlpha * (p / 0.15)
               : p > 0.7  ? sp.maxAlpha * (1 - (p - 0.7) / 0.3)
               : sp.maxAlpha;
      if (sp.life >= sp.maxLife || sp.y < 0) sp.reset();
    }
  }
}

// ── Particle data classes ──────────────────────────────────
class HazeParticle {
  double x, y, radius, vx, vy, targetAlpha, maxLife, alpha = 0, life = 0;
  final int r, g, b;
  HazeParticle({required this.x, required this.y, required this.radius,
    required this.vx, required this.vy, required this.targetAlpha,
    required this.maxLife, required this.r, required this.g, required this.b});
}

class FleckParticle {
  double ang, d, spd, radius, maxAlpha, alpha = 0, life, maxLife, x = 0, y = 0;
  final double W, H;
  final int r, g, b;
  FleckParticle({required this.ang, required this.d, required this.spd,
    required this.radius, required this.maxAlpha, required this.r,
    required this.g, required this.b, required this.life,
    required this.maxLife, required this.W, required this.H});
}

class SparkleParticle {
  double x, y, radius, vx, vy, maxAlpha, maxLife, alpha = 0, life = 0;
  final double W, H;
  final int r, g, b;
  final math.Random rng;
  SparkleParticle({required this.x, required this.y, required this.radius,
    required this.vx, required this.vy, required this.maxAlpha,
    required this.maxLife, required this.r, required this.g, required this.b,
    required this.W, required this.H, required this.rng});
  void reset() {
    x = rng.nextDouble() * W; y = H; life = 0;
    vx = (rng.nextDouble() - 0.5) * 0.5;
    vy = -0.3 - rng.nextDouble() * 0.4;
  }
}

// ── Painter data classes ───────────────────────────────────
class _ParDef {
  final double xr, spd, amp, ph, al;
  final List<int> col;
  const _ParDef(this.xr, this.col, this.spd, this.amp, this.ph, this.al);
}

class _LaserDef {
  final double xr, spd, amp, ph;
  final List<int> col;
  const _LaserDef(this.xr, this.col, this.spd, this.amp, this.ph);
}
