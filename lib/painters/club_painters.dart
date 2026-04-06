import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

// When showFullScene:true  → animated club scene (splash only)
// When showFullScene:false → static dark bg (all inner screens, zero GPU cost)
class AnimatedClubBackground extends StatelessWidget {
  final Widget child;
  final bool showFullScene;
  const AnimatedClubBackground({
    super.key,
    required this.child,
    this.showFullScene = false,
  });
  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Positioned.fill(
        child: showFullScene ? const _AnimatedScene() : const _StaticBg(),
      ),
      child,
    ]);
  }
}

// ── Animated scene (splash only) ──────────────────────────
//
// Replace the URL below (or swap to Image.asset) to use your
// own club photo. Recommended: 800-1200px wide, portrait crop.
// Drop the file in assets/images/ and use:
//   Image.asset('assets/images/club_bg.jpg', fit: BoxFit.cover)
//
const _kClubPhotoUrl =
    'https://images.unsplash.com/photo-1516450360452-9312f5e86fc7'
    '?w=900&q=90&fit=crop&crop=entropy';

class _AnimatedScene extends StatefulWidget {
  const _AnimatedScene();
  @override State<_AnimatedScene> createState() => _AnimatedSceneState();
}

class _AnimatedSceneState extends State<_AnimatedScene>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late ClubParticleSystem _particles;
  double _t = 0;
  bool _skipFrame = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 100))
      ..repeat();
    _particles = ClubParticleSystem(390, 780);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      // ── Real photo background ──────────────────────────
      Image.network(
        _kClubPhotoUrl,
        fit: BoxFit.cover,
        // Warm magenta-purple tint — high red component kills blue, adds pink
        color: const Color(0xFFCC1177).withValues(alpha: 0.62),
        colorBlendMode: BlendMode.multiply,
        // While loading, show the app's dark bg colour
        frameBuilder: (_, child, frame, __) =>
            frame != null ? child : const ColoredBox(color: Color(0xFF120025)),
        errorBuilder: (_, __, ___) => Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1A0B32), Color(0xFF080015)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ),

      // ── Animated laser / confetti overlay ─────────────
      AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          _skipFrame = !_skipFrame;
          if (!_skipFrame) {
            _t += 0.033;
            _particles.tick(_t);
          }
          return CustomPaint(painter: FullClubScenePainter(_t, _particles));
        },
      ),
    ]);
  }
}

// ── Static background (all inner screens) ─────────────────
class _StaticBg extends StatelessWidget {
  const _StaticBg();
  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _StaticBgPainter());
}

class _StaticBgPainter extends CustomPainter {
  const _StaticBgPainter();

  @override
  void paint(Canvas c, Size s) {
    final W = s.width, H = s.height;
    c.drawRect(Rect.fromLTWH(0, 0, W, H), Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF0B0015), Color(0xFF110020), Color(0xFF0B0015)],
        stops: [0.0, 0.5, 1.0],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, W, H)));
    _blob(c, W * 0.15, H * 0.10, 220, const Color(0x157C4DFF));
    _blob(c, W * 0.70, H * 0.15, 200, const Color(0x15EC4899));
    _blob(c, W * 0.45, H * 0.55, 185, const Color(0x1000E5FF));
    _blob(c, W * 0.50, H * 0.75, 170, const Color(0x107C4DFF));
  }

  static void _blob(Canvas c, double x, double y, double r, Color col) {
    c.drawCircle(Offset(x, y), r, Paint()
      ..shader = RadialGradient(colors: [col, Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(x, y), radius: r)));
  }

  @override
  bool shouldRepaint(_StaticBgPainter old) => false;
}

// ══════════════════════════════════════════════════════════
//  FULL CLUB SCENE PAINTER  — splash screen background
//  Matches the image: central spotlight, X-crossing lasers,
//  confetti, crowd silhouettes, mirror ball.
// ══════════════════════════════════════════════════════════
class FullClubScenePainter extends CustomPainter {
  final double t;
  final ClubParticleSystem ps;
  FullClubScenePainter(this.t, this.ps);

  // Two source clusters fanning outward — no near-vertical beams.
  // angle = radians from vertical (+ = right, − = left). Beams fan downward.
  static const _beams = [
    // ── Left source (xr=0.36) ─────────────────────────────
    _BeamDef(0.36, 0.06, -1.10, 0.0012, 0.028, 0.0, [255,  60, 130]), // red-pink far-L
    _BeamDef(0.36, 0.06, -0.78, 0.0015, 0.024, 1.2, [175,  80, 255]), // purple
    _BeamDef(0.36, 0.06, -0.42, 0.0010, 0.020, 2.5, [255, 255, 255]), // white
    _BeamDef(0.36, 0.06,  0.68, 0.0014, 0.026, 3.0, [200, 120, 255]), // violet
    // ── Right source (xr=0.64) ────────────────────────────
    _BeamDef(0.64, 0.06, -0.68, 0.0014, 0.026, 0.5, [200, 120, 255]), // violet
    _BeamDef(0.64, 0.06,  0.42, 0.0010, 0.020, 0.3, [255, 255, 255]), // white
    _BeamDef(0.64, 0.06,  0.78, 0.0015, 0.024, 2.8, [175,  80, 255]), // purple
    _BeamDef(0.64, 0.06,  1.10, 0.0012, 0.028, 1.5, [255,  60, 130]), // red-pink far-R
  ];

  @override
  void paint(Canvas c, Size s) {
    final W = s.width, H = s.height;

    // ── 1. Depth gradient overlay ─────────────────────────
    c.drawRect(Rect.fromLTWH(0, 0, W, H), Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF1A0010).withValues(alpha: 0.55),
          Colors.transparent,
          const Color(0xFF1A0010).withValues(alpha: 0.70),
        ],
        stops: const [0.0, 0.45, 1.0],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, W, H)));

    // ── 2. Laser beams ────────────────────────────────────
    for (final b in _beams) {
      _drawBeam(c, W, H, b);
    }

    // ── 3. Source-point hotspots ──────────────────────────
    for (final sx in [0.38, 0.50, 0.62]) {
      final pulse = 0.55 + 0.35 * math.sin(t * 0.18 + sx * 5);
      c.drawCircle(
        Offset(sx * W, 0.06 * H),
        6 + pulse * 4,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.55 * pulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      c.drawCircle(
        Offset(sx * W, 0.06 * H),
        2.5,
        Paint()..color = Colors.white.withValues(alpha: 0.90),
      );
    }

    // ── 4. Mirror ball flecks ─────────────────────────────
    for (final f in ps.flecks) {
      if (f.alpha < 0.02) continue;
      c.drawCircle(Offset(f.x, f.y), f.radius,
          Paint()..color = Color.fromRGBO(f.r, f.g, f.b, f.alpha));
    }

    // ── 5. Vignette ───────────────────────────────────────
    c.drawRect(Rect.fromLTWH(0, 0, W, H), Paint()
      ..shader = RadialGradient(
        colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
        stops: const [0.25, 1.0],
      ).createShader(Rect.fromCircle(
          center: Offset(W / 2, H * 0.42), radius: H * 0.82)));
  }

  // Volumetric club beam — thick atmospheric shaft cutting through haze.
  void _drawBeam(Canvas c, double W, double H, _BeamDef b) {
    final sx  = b.sxr * W;
    final sy  = b.syr * H;
    final ang = b.angle + math.sin(t * b.spd + b.ph) * b.amp;
    final len = H * 1.5;
    final ex  = sx + math.sin(ang) * len;
    final ey  = sy + math.cos(ang) * len;
    final fk  = 0.65 + 0.35 * math.sin(t * 0.11 + b.ph);

    final start = Offset(sx, sy);
    final end   = Offset(ex, ey);
    final r = b.col[0], g = b.col[1], bl = b.col[2];

    // Pass 1 — atmospheric scatter (haze volume)
    c.drawLine(start, end, Paint()
      ..color = Color.fromRGBO(r, g, bl, 0.06 * fk)
      ..strokeWidth = 44.0
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24));

    // Pass 2 — medium volumetric body
    c.drawLine(start, end, Paint()
      ..color = Color.fromRGBO(r, g, bl, 0.18 * fk)
      ..strokeWidth = 14.0
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));

    // Pass 3 — inner bright shaft
    c.drawLine(start, end, Paint()
      ..color = Color.fromRGBO(r, g, bl, 0.52 * fk)
      ..strokeWidth = 4.5
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));

    // Pass 4 — bright core
    c.drawLine(start, end, Paint()
      ..color = Color.fromRGBO(r, g, bl, 0.90 * fk)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke);

    // Pass 5 — white specular centre
    c.drawLine(start, end, Paint()
      ..color = Colors.white.withValues(alpha: 0.45 * fk)
      ..strokeWidth = 0.7
      ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(FullClubScenePainter old) => true;
}

// ══════════════════════════════════════════════════════════
//  SUBTLE BACKGROUND PAINTER (inner screens)
// ══════════════════════════════════════════════════════════
class SubtleBgPainter extends CustomPainter {
  final double t;
  final ClubParticleSystem ps;
  SubtleBgPainter(this.t, this.ps);

  @override
  void paint(Canvas c, Size s) {
    final W = s.width, H = s.height;
    c.drawRect(Rect.fromLTWH(0, 0, W, H), Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF0B0015), Color(0xFF110020), Color(0xFF0B0015)],
        stops: [0.0, 0.5, 1.0],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, W, H)));

    for (int i = 0; i < 3; i++) {
      final blobX  = [0.15, 0.7, 0.45][i] * W;
      final blobY  = [0.1, 0.15, 0.55][i] * H;
      final blobR  = [220.0, 200.0, 185.0][i];
      final pulse  = 0.10 + 0.035 * math.sin(t * 0.3 + i * 1.8);
      final colors = [AppColors.primary, AppColors.secondary, AppColors.cyan];
      c.drawCircle(Offset(blobX, blobY), blobR, Paint()
        ..shader = RadialGradient(colors: [
          colors[i].withValues(alpha: pulse),
          Colors.transparent,
        ]).createShader(Rect.fromCircle(center: Offset(blobX, blobY), radius: blobR)));
    }

    final vPulse = 0.08 + 0.02 * math.sin(t * 0.22 + 1.5);
    c.drawCircle(Offset(W * 0.5, H * 0.75), 170, Paint()
      ..shader = RadialGradient(colors: [
        AppColors.violet.withValues(alpha: vPulse),
        Colors.transparent,
      ]).createShader(Rect.fromCircle(center: Offset(W * 0.5, H * 0.75), radius: 170)));

    for (final sp in ps.sparkles) {
      if (sp.alpha < 0.01) continue;
      c.drawCircle(Offset(sp.x, sp.y), sp.radius,
          Paint()..color = Color.fromRGBO(sp.r, sp.g, sp.b, sp.alpha));
    }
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

  late List<HazeParticle>      hazeParticles;
  late List<FleckParticle>     flecks;
  late List<SparkleParticle>   sparkles;

  ClubParticleSystem(this.W, this.H) { _init(); }

  void _init() {
    // Haze
    final hazeColors = [[168,85,247],[192,50,255],[124,58,237]];
    hazeParticles = List.generate(8, (_) {
      final col = hazeColors[_rng.nextInt(hazeColors.length)];
      return HazeParticle(
        x: _rng.nextDouble() * W,
        y: 200 + _rng.nextDouble() * 450,
        radius: 80 + _rng.nextDouble() * 140,
        vx: (_rng.nextDouble() - 0.5) * 0.18,
        vy: -0.05 - _rng.nextDouble() * 0.05,
        targetAlpha: 0.06 + _rng.nextDouble() * 0.05,
        maxLife: 500 + _rng.nextDouble() * 400,
        r: col[0], g: col[1], b: col[2],
      );
    });

    // Mirror ball flecks
    final fleckColors = [[255,255,255],[225,180,255],[170,110,255],[195,230,255]];
    flecks = List.generate(22, (_) {
      final col = fleckColors[_rng.nextInt(fleckColors.length)];
      return FleckParticle(
        ang: _rng.nextDouble() * math.pi * 2,
        d: 25 + _rng.nextDouble() * math.min(W, H) * 0.50,
        spd: 0.0052 + _rng.nextDouble() * 0.0098,
        radius: 1.8 + _rng.nextDouble() * 3.2,
        maxAlpha: 0.60 + _rng.nextDouble() * 0.40,
        r: col[0], g: col[1], b: col[2],
        life: _rng.nextDouble() * 60,
        maxLife: 25 + _rng.nextDouble() * 70,
        W: W, H: H,
      );
    });

    // Sparkles (inner screens)
    final sparkColors = [[123,97,255],[255,61,129],[0,229,255],[200,160,255]];
    sparkles = List.generate(15, (_) {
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
    // Haze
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

    // Flecks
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
      f.x = W * 0.72 + math.cos(a) * f.d;  // orbit mirror ball position
      f.y = 55 + math.sin(a) * f.d * 0.42;
    }

    // Sparkles
    for (final sp in sparkles) {
      sp.x += sp.vx; sp.y += sp.vy; sp.life++;
      final p = sp.life / sp.maxLife;
      sp.alpha = p < 0.15 ? sp.maxAlpha * (p / 0.15)
               : p > 0.7  ? sp.maxAlpha * (1 - (p - 0.7) / 0.3)
               : sp.maxAlpha;
      if (sp.life >= sp.maxLife || sp.y < 0) { sp.reset(); }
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

// ── Beam config ────────────────────────────────────────────
class _BeamDef {
  final double sxr, syr, angle, spd, amp, ph;
  final List<int> col;
  const _BeamDef(this.sxr, this.syr, this.angle, this.spd, this.amp, this.ph, this.col);
}
