// FILE: lib/widgets/widgets.dart
// ClubPing Widgets v5.5
//
// Key upgrades from v5:
//   - HolographicProfileCard: real Image.network with holographic fallback,
//     chromatic aberration painter on drag, deeper glass blur (sigmaX/Y=18),
//     asymmetric card tilt, richer info panel gradient
//   - PingButton: bass-drop with particle drag physics + screen pulse broadcast
//   - SkipButton: red zap with border flash wave
//   - PrevButton: gold rewind with trail decay
//   - _WristbandBadge: seeded tilt + independent pulse rate
//   - Everything: jittered tracking, asymmetric glow, no two elements identical

import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../models/models.dart';

// ══ NEON LOGO ═════════════════════════════════════════════
class NeonLogo extends StatelessWidget {
  final double fontSize;
  const NeonLogo({super.key, this.fontSize = 48});
  @override
  Widget build(BuildContext context) => RichText(text: TextSpan(children: [
    TextSpan(text: 'Club', style: GoogleFonts.spaceGrotesk(
      fontSize: fontSize, fontWeight: FontWeight.w800, color: Colors.white,
      letterSpacing: jitteredTracking(1, -0.4),
      shadows: neonTextGlow(AppColors.cyan))),
    TextSpan(text: 'Ping', style: GoogleFonts.spaceGrotesk(
      fontSize: fontSize, fontWeight: FontWeight.w800, color: Colors.white,
      letterSpacing: jitteredTracking(2, 0.2),
      shadows: neonTextGlow(AppColors.magenta))),
  ]));
}

class NeonLogoSmall extends StatelessWidget {
  const NeonLogoSmall({super.key});
  @override
  Widget build(BuildContext context) => RichText(text: TextSpan(children: [
    TextSpan(text: 'Club', style: GoogleFonts.spaceGrotesk(
      fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white,
      letterSpacing: jitteredTracking(3, -0.3),
      shadows: neonTextGlow(AppColors.cyan, intensity: 0.7))),
    TextSpan(text: 'Ping', style: GoogleFonts.spaceGrotesk(
      fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white,
      letterSpacing: jitteredTracking(4, 0.1),
      shadows: neonTextGlow(AppColors.magenta, intensity: 0.7))),
  ]));
}

// ══ GLASS CARD ════════════════════════════════════════════
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final Color? borderColor;
  final double borderWidth;
  final bool blur;
  final Gradient? gradient;

  const GlassCard({super.key, required this.child, this.padding,
    this.borderRadius = 20, this.borderColor, this.borderWidth = 1,
    this.blur = true, this.gradient});

  @override
  Widget build(BuildContext context) {
    Widget inner = Container(
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: gradient ?? const LinearGradient(
          colors: [Color(0x18FFFFFF), Color(0x08FFFFFF)],
          begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? Colors.white.withOpacity(0.14),
          width: borderWidth)),
      child: child);
    if (!blur) return inner;
    return ClipRRect(borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12), child: inner));
  }
}

// ══ NEON PARTICLE ═════════════════════════════════════════
class NeonParticle {
  final double angle, speed, drag, size, rotationSpeed;
  final Color color;
  const NeonParticle({
    required this.angle, required this.speed,
    required this.size,  required this.color,
    required this.rotationSpeed, this.drag = 0.92,
  });

  static List<NeonParticle> spawnBurstFor(int seed) {
    final rng = math.Random(seed);
    final count = rng.nextBool() ? 9 : 11;
    const colors = [AppColors.magenta, AppColors.cyan, AppColors.violet,
                    AppColors.gold, Colors.white];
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

// ══ SOFT CARD ═════════════════════════════════════════════
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const SoftCard({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) => Container(
    padding: padding ?? const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );
}

// ══ PARTICLE BURST ════════════════════════════════════════
// Sits inside a Stack above buttons; uses drag-physics so each particle
// decelerates at its own rate.
class _ParticleBurst extends StatefulWidget {
  final List<NeonParticle> particles;
  final VoidCallback onComplete;
  const _ParticleBurst({required this.particles, required this.onComplete});
  @override
  State<_ParticleBurst> createState() => _ParticleBurstState();
}

class _ParticleBurstState extends State<_ParticleBurst>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    final dur = 400 + (widget.particles.length - 7) * 22;
    _ctrl = AnimationController(vsync: this, duration: Duration(milliseconds: dur));
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutExpo);
    _ctrl.forward().then((_) => widget.onComplete());
  }
  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _anim,
    builder: (_, __) => CustomPaint(
      painter: _BurstPainter(widget.particles, _anim.value),
      size: Size.infinite));
}

class _BurstPainter extends CustomPainter {
  final List<NeonParticle> particles;
  final double progress;
  _BurstPainter(this.particles, this.progress);
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    for (final p in particles) {
      // Drag physics: distance = integral of (speed * drag^t)
      final dist  = p.speed * (1 - math.pow(p.drag, progress * 30)) / (1 - p.drag) * 3.2;
      final x     = cx + math.cos(p.angle) * dist;
      final y     = cy + math.sin(p.angle) * dist;
      final sz    = p.size * (1 - progress * 0.65);
      final alpha = (1 - progress * progress).clamp(0.0, 1.0);
      if (sz < 0.25 || alpha < 0.02) continue;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rotationSpeed * progress);
      if (progress < 0.45) {
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: sz * 0.55, height: sz * 2.3),
          Paint()..color = p.color.withOpacity(alpha * 0.9)
                 ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, sz * 0.5));
      } else {
        canvas.drawCircle(Offset.zero, sz,
          Paint()..color = p.color.withOpacity(alpha * 0.75)
                 ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, sz * 0.8));
      }
      canvas.restore();
    }
  }
  @override
  bool shouldRepaint(_BurstPainter old) => old.progress != progress;
}

// ══ PING BUTTON v5.5 ══════════════════════════════════════
// Bass drop on press: strong compress, multi-layer glow burst,
// 9–11 particle explosion with drag physics, screen ambient pulse.
class PingButton extends StatefulWidget {
  final VoidCallback onPressed;
  final String label;
  final double height;
  // Optional: broadcast ambient pulse to parent background
  final VoidCallback? onBassHit;

  const PingButton({super.key, required this.onPressed,
    this.label = 'Ping!', this.height = 62, this.onBassHit});
  @override
  State<PingButton> createState() => _PingButtonState();
}

class _PingButtonState extends State<PingButton> with TickerProviderStateMixin {
  late AnimationController _pressCtrl, _glowCtrl;
  late Animation<double> _scale, _glow;
  bool _showBurst = false;
  List<NeonParticle> _particles = [];

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 82));
    _scale = Tween<double>(begin: 1.0, end: 0.89).animate(
        CurvedAnimation(parent: _pressCtrl, curve: Curves.easeInQuart));
    _glowCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
    _glow = Tween<double>(begin: 1.0, end: 2.0).animate(
        CurvedAnimation(parent: _glowCtrl, curve: Curves.easeOutCubic));
  }
  @override
  void dispose() { _pressCtrl.dispose(); _glowCtrl.dispose(); super.dispose(); }

  void _fire() {
    _pressCtrl.reverse();
    final seed = DateTime.now().millisecondsSinceEpoch;
    setState(() {
      _particles = NeonParticle.spawnBurstFor(seed);
      _showBurst = true;
    });
    _glowCtrl.forward(from: 0);
    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(milliseconds: 55), () {
      if (mounted) HapticFeedback.lightImpact();
    });
    widget.onBassHit?.call();
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) { HapticFeedback.mediumImpact(); _pressCtrl.forward(); },
      onTapUp: (_) => _fire(),
      onTapCancel: () => _pressCtrl.reverse(),
      child: AnimatedBuilder(
        animation: Listenable.merge([_pressCtrl, _glowCtrl]),
        builder: (_, __) => Transform.scale(
          scale: _scale.value,
          child: SizedBox(
            height: widget.height + 32,
            child: Stack(alignment: Alignment.center, children: [
              if (_showBurst) Positioned.fill(child: _ParticleBurst(
                particles: _particles,
                onComplete: () { if (mounted) setState(() => _showBurst = false); })),
              Container(
                height: widget.height,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF00AA), Color(0xFF9D00FF)],
                    begin: Alignment.centerLeft, end: Alignment.centerRight),
                  borderRadius: BorderRadius.circular(widget.height / 2),
                  boxShadow: [
                    BoxShadow(color: AppColors.magenta.withOpacity(0.60 * _glow.value),
                        blurRadius: 22 * _glow.value, spreadRadius: 1),
                    BoxShadow(color: AppColors.violet.withOpacity(0.40 * _glow.value),
                        blurRadius: 46 * _glow.value),
                    // Asymmetric third layer — no other button has this
                    BoxShadow(color: AppColors.cyan.withOpacity(0.07 * _glow.value),
                        blurRadius: 72 * _glow.value, offset: const Offset(-5, 0)),
                  ]),
                child: Stack(children: [
                  Positioned.fill(child: ClipRRect(
                    borderRadius: BorderRadius.circular(widget.height / 2),
                    child: Container(decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0x36FFFFFF), Colors.transparent],
                        begin: Alignment.topLeft, end: Alignment.bottomRight))))),
                  const Center(child: Icon(Icons.bolt_rounded, color: Colors.white, size: 28)),
                ]),
              ),
            ]),
          ))));
  }
}

// ══ SKIP BUTTON v5.5 ══════════════════════════════════════
// Electric red zap: easeInCubic compress, border flash, 7 asymmetric sparks.
class SkipButton extends StatefulWidget {
  final VoidCallback onPressed;
  const SkipButton({super.key, required this.onPressed});
  @override State<SkipButton> createState() => _SkipButtonState();
}

class _SkipButtonState extends State<SkipButton> with TickerProviderStateMixin {
  late AnimationController _pressCtrl, _zapCtrl;
  late Animation<double> _scale, _zapFade, _borderFlash;
  bool _showZap = false;
  List<NeonParticle> _zap = [];

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 108));
    _scale = Tween<double>(begin: 1.0, end: 0.91).animate(
        CurvedAnimation(parent: _pressCtrl, curve: Curves.easeInCubic));
    _zapCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 290));
    _zapFade    = CurvedAnimation(parent: _zapCtrl, curve: Curves.easeOutQuint);
    _borderFlash = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _zapCtrl, curve: Curves.easeInExpo));
  }
  @override void dispose() { _pressCtrl.dispose(); _zapCtrl.dispose(); super.dispose(); }

  void _fire() {
    HapticFeedback.heavyImpact();
    _pressCtrl.reverse();
    setState(() {
      _zap = NeonParticle.spawnZap(DateTime.now().millisecondsSinceEpoch);
      _showZap = true;
    });
    _zapCtrl.forward(from: 0).then((_) { if (mounted) setState(() => _showZap = false); });
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) { HapticFeedback.lightImpact(); _pressCtrl.forward(); },
      onTapUp: (_) => _fire(),
      onTapCancel: () => _pressCtrl.reverse(),
      child: AnimatedBuilder(
        animation: Listenable.merge([_pressCtrl, _zapCtrl]),
        builder: (_, __) => Transform.scale(
          scale: _scale.value,
          child: SizedBox(
            height: 62 + 22,
            child: Stack(alignment: Alignment.center, children: [
              if (_showZap) Positioned.fill(child: _ParticleBurst(
                particles: _zap, onComplete: () {})),
              Container(
                height: 62,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(31),
                  border: Border.all(
                    color: Color.lerp(AppColors.nope.withOpacity(0.7), Colors.white,
                        _borderFlash.value * (1 - _zapFade.value))!,
                    width: 1.5 + _borderFlash.value * 1.6),
                  color: AppColors.nope.withOpacity(0.08 + _borderFlash.value * 0.09),
                  boxShadow: [BoxShadow(
                    color: AppColors.nope.withOpacity(
                        0.22 + _borderFlash.value * 0.58 * (1 - _zapFade.value)),
                    blurRadius: 16 + _borderFlash.value * 26)]),
                child: const Center(child: Icon(Icons.close_rounded, color: AppColors.nope, size: 28))),
            ])))));
  }
}

// ══ PREV BUTTON v5.5 ══════════════════════════════════════
// Gold rewind: easeInOut compress (softer), 5 shallow trailing streaks.
class PrevButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final bool locked;
  const PrevButton({super.key, this.onPressed, this.locked = false});
  @override State<PrevButton> createState() => _PrevButtonState();
}

class _PrevButtonState extends State<PrevButton> with TickerProviderStateMixin {
  late AnimationController _pressCtrl, _trailCtrl;
  late Animation<double> _scale, _trailAnim;
  bool _showTrail = false;
  List<NeonParticle> _trail = [];

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 93));
    _scale = Tween<double>(begin: 1.0, end: 0.94).animate(
        CurvedAnimation(parent: _pressCtrl, curve: Curves.easeInOut));
    _trailCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 490));
    _trailAnim = CurvedAnimation(parent: _trailCtrl, curve: Curves.easeOutQuart);
  }
  @override void dispose() { _pressCtrl.dispose(); _trailCtrl.dispose(); super.dispose(); }

  void _fire() {
    _pressCtrl.reverse();
    if (!widget.locked) {
      setState(() {
        _trail = NeonParticle.spawnRewind(DateTime.now().millisecondsSinceEpoch);
        _showTrail = true;
      });
      _trailCtrl.forward(from: 0).then((_) { if (mounted) setState(() => _showTrail = false); });
      HapticFeedback.selectionClick();
    }
    widget.onPressed?.call();
  }

  void _showProDialog(BuildContext ctx) {
    showDialog(
      context: ctx,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF120020),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ShaderMask(
              shaderCallback: (b) => AppColors.goldGradient.createShader(b),
              child: const Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 52)),
            const SizedBox(height: 16),
            Text('Upgrade to Pro', style: GoogleFonts.spaceGrotesk(
              fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 10),
            Text('Rewind lets you revisit profiles you already skipped. Go Pro to unlock it.',
              style: GoogleFonts.spaceGrotesk(fontSize: 14, color: Colors.white60, height: 1.5),
              textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Container(
              width: double.infinity, height: 52,
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(26)),
              child: TextButton(
                onPressed: () => Navigator.pop(_),
                child: Text('Get Pro', style: GoogleFonts.spaceGrotesk(
                  fontSize: 16, fontWeight: FontWeight.w800, color: Colors.black)))),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pop(_),
              child: Text('Maybe later', style: GoogleFonts.spaceGrotesk(
                fontSize: 13, color: Colors.white38))),
          ]))));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _pressCtrl.forward(),
      onTapUp: (_) => widget.locked ? _showProDialog(context) : _fire(),
      onTapCancel: () => _pressCtrl.reverse(),
      child: AnimatedBuilder(
        animation: Listenable.merge([_pressCtrl, _trailCtrl]),
        builder: (_, __) => Transform.scale(
          scale: _scale.value,
          child: SizedBox(
            height: 62 + 22,
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
              if (_showTrail) Positioned.fill(child: _ParticleBurst(
                particles: _trail, onComplete: () {})),
              Container(
                height: 62, width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(31),
                  border: Border.all(
                    color: Colors.white.withOpacity(
                        0.12 + _trailAnim.value * (1 - _trailAnim.value) * 0.55),
                    width: 1.2),
                  color: Colors.white.withOpacity(0.05),
                  boxShadow: [BoxShadow(
                    color: AppColors.gold.withOpacity(
                        _trailAnim.value * (1 - _trailAnim.value) * 0.65),
                    blurRadius: 22)]),
                child: Center(child: Icon(Icons.undo_rounded,
                  color: widget.locked ? AppColors.t3 : AppColors.t2, size: 22))),
            ])))));
  }
}

// ══ HOLOGRAPHIC PROFILE CARD v5.6 ═════════════════════════
// Fully StatelessWidget — zero internal AnimationControllers.
// Shimmer is static (phase derived from profile id hash), all other
// effects driven purely by percentX. Butter-smooth swipes guaranteed.
class HolographicProfileCard extends StatelessWidget {
  final Profile profile;
  final double percentX;
  final bool isNewHere;

  const HolographicProfileCard({
    super.key, required this.profile,
    required this.percentX, this.isNewHere = false,
  });

  @override
  Widget build(BuildContext context) {
    final likeA = (percentX / 100).clamp(0.0, 1.0);
    final nopeA = (-percentX / 100).clamp(0.0, 1.0);
    final tiltDeg = percentX * 0.028 + (isNewHere ? -1.2 : 0.45);
    // Static shimmer phase unique to each profile — no animation needed
    final staticPhase = (profile.id.hashCode % 100) / 100.0;

    return Transform.rotate(
      angle: tiltDeg * math.pi / 180,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: likeA > 0.1
                ? AppColors.cyan.withOpacity(likeA * 0.85)
                : nopeA > 0.1
                    ? AppColors.nope.withOpacity(nopeA * 0.85)
                    : Colors.white.withOpacity(0.08),
            width: 1.5),
          boxShadow: likeA > 0.1
              ? neonGlow(AppColors.cyan, intensity: likeA * 0.88)
              : nopeA > 0.1
                  ? neonGlow(AppColors.nope, intensity: nopeA * 0.88)
                  : [BoxShadow(color: Colors.black.withOpacity(0.6), blurRadius: 34)]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: Stack(fit: StackFit.expand, children: [

            // ── Photo ───────────────────────────────────────
            Image.network(
              profile.photoUrl,
              fit: BoxFit.cover,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : _buildFallback(),
              errorBuilder: (_, __, ___) => _buildFallback()),

            // ── Static holographic shimmer ──────────────────
            CustomPaint(painter: _LiquidShimmerPainter(staticPhase, percentX)),

            // ── Chromatic aberration ────────────────────────
            CustomPaint(
              painter: _ChromaticAberrationPainter(
                percentX,
                percentX > 0 ? AppColors.cyan : AppColors.nope)),

            // ── CRT edge distortion ─────────────────────────
            CustomPaint(
              painter: _CRTEdgePainter(
                percentX,
                percentX > 0 ? AppColors.cyan : AppColors.nope)),

            // ── Deep gradient overlay ───────────────────────
            Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent, Colors.transparent,
                  Colors.black.withOpacity(0.35),
                  Colors.black.withOpacity(0.92),
                ],
                stops: const [0, 0.36, 0.60, 1])))),

            // ── PING stamp ─────────────────────────────────
            if (likeA > 0.05)
              Positioned(top: 64, left: 22,
                child: Opacity(opacity: likeA, child: Transform.rotate(angle: -0.18,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.cyan, width: 2.5),
                      borderRadius: BorderRadius.circular(10),
                      color: AppColors.cyan.withOpacity(0.1),
                      boxShadow: neonGlow(AppColors.cyan, intensity: likeA)),
                    child: Text('PING', style: GoogleFonts.spaceGrotesk(
                      fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.cyan,
                      letterSpacing: jitteredTracking(8, 2.0),
                      shadows: neonTextGlow(AppColors.cyan))))))),

            // ── SKIP stamp ─────────────────────────────────
            if (nopeA > 0.05)
              Positioned(top: 64, right: 22,
                child: Opacity(opacity: nopeA, child: Transform.rotate(angle: 0.21,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.nope, width: 2.5),
                      borderRadius: BorderRadius.circular(10),
                      color: AppColors.nope.withOpacity(0.1),
                      boxShadow: neonGlow(AppColors.nope, intensity: nopeA)),
                    child: Text('SKIP', style: GoogleFonts.spaceGrotesk(
                      fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.nope,
                      letterSpacing: jitteredTracking(9, 2.0),
                      shadows: neonTextGlow(AppColors.nope))))))),

            // ── VIP Wristband: distance ─────────────────────
            Positioned(top: 18, right: 14,
              child: _WristbandBadge(
                label: profile.distance,
                color: AppColors.cyan,
                seed: profile.name.hashCode)),

            // ── VIP Wristband: new here ─────────────────────
            if (isNewHere)
              Positioned(top: 18, left: 14,
                child: _WristbandBadge(
                  label: 'NEW HERE',
                  color: AppColors.gold,
                  seed: profile.name.hashCode + 7)),

            // ── Info panel ─────────────────────────────────
            Positioned(bottom: 0, left: 0, right: 0,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(27)),
                child: Container(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        Colors.black.withOpacity(0.55),
                        Colors.black.withOpacity(0.88),
                        const Color(0xFF080010).withOpacity(0.95),
                      ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                      border: Border(top: BorderSide(
                          color: Colors.white.withOpacity(0.15), width: 0.8))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Expanded(child: Text(
                          '${profile.name}, ${profile.age}',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white,
                            letterSpacing: jitteredTracking(profile.name.hashCode, -0.2),
                            shadows: neonTextGlow(AppColors.cyan, intensity: 0.28)))),
                        Padding(padding: const EdgeInsets.only(bottom: 3),
                          child: Row(children: [
                            const Icon(Icons.place_outlined, size: 13, color: AppColors.t2),
                            const SizedBox(width: 2),
                            Text(profile.location,
                              style: GoogleFonts.spaceGrotesk(fontSize: 13, color: AppColors.t2)),
                          ])),
                      ]),
                      const SizedBox(height: 7),
                      Text(profile.bio, style: GoogleFonts.spaceGrotesk(
                        fontSize: 14, color: Colors.white.withOpacity(0.72), height: 1.4),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 10),
                      Wrap(spacing: 6, runSpacing: 6,
                        children: profile.tags
                            .map((tag) => TagChip(label: tag, small: true)).toList()),
                    ]))))
          ]),
        ),
      ),
    );
  }

  Widget _buildFallback() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFF0D0828), Color(0xFF080020), Color(0xFF05001A)],
        begin: Alignment.topLeft, end: Alignment.bottomRight)),
    child: Center(child: Text(profile.initial, style: GoogleFonts.spaceGrotesk(
      fontSize: 110, fontWeight: FontWeight.w800,
      color: AppColors.cyan.withOpacity(0.22)))));
}

// ── Liquid-metal shimmer painter v6 ──────────────────────
// Much more visible: persistent iridescent wash + 2 traveling liquid bands.
class _LiquidShimmerPainter extends CustomPainter {
  final double phase;
  final double percentX;
  const _LiquidShimmerPainter(this.phase, this.percentX);

  @override
  void paint(Canvas canvas, Size size) {
    final W = size.width, H = size.height;

    // 1. Always-on iridescent wash — the holographic base coat
    final iriAlpha = 0.11 + 0.05 * math.sin(phase * math.pi * 2);
    canvas.drawRect(Rect.fromLTWH(0, 0, W, H), Paint()
      ..shader = LinearGradient(colors: [
        AppColors.cyan.withOpacity(iriAlpha),
        AppColors.violet.withOpacity(iriAlpha * 0.75),
        AppColors.magenta.withOpacity(iriAlpha * 0.55),
        AppColors.cyan.withOpacity(iriAlpha * 0.8),
      ], stops: const [0.0, 0.3, 0.65, 1.0],
         begin: Alignment.topLeft, end: Alignment.bottomRight)
        .createShader(Rect.fromLTWH(0, 0, W, H))
      ..blendMode = ui.BlendMode.screen);

    // 2. Two traveling liquid bands
    final swipeFade = (1 - (percentX.abs() / 90)).clamp(0.2, 1.0);
    for (int band = 0; band < 2; band++) {
      final ph = phase + band * 0.5;
      final topPts = <Offset>[], botPts = <Offset>[];
      const steps = 48;
      for (int i = 0; i <= steps; i++) {
        final prog = i / steps;
        final w1 = math.sin(prog * math.pi * 3.2 + ph * math.pi * 2) * 30;
        final w2 = math.sin(prog * math.pi * 1.8 + ph * math.pi * 1.5 + 1.3) * 15;
        final yBase = (band == 0 ? H * 0.08 : H * 0.52);
        final bandH  = H * 0.20;
        topPts.add(Offset(prog * W, yBase + w1 + w2));
        botPts.add(Offset(prog * W, yBase + bandH + w1 * 0.6 + w2 * 1.2));
      }
      final path = Path()..moveTo(topPts.first.dx, topPts.first.dy);
      for (final p in topPts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      for (final p in botPts.reversed) {
        path.lineTo(p.dx, p.dy);
      }
      path.close();

      final ctr = W * (ph * 1.55 % 1.4 - 0.2);
      final a = (0.32 + 0.22 * swipeFade) * (band == 0 ? 1.0 : 0.75);
      final colors = band == 0
          ? [Colors.transparent, Colors.white.withOpacity(a),
             AppColors.cyan.withOpacity(a * 0.85), Colors.transparent]
          : [Colors.transparent, AppColors.magenta.withOpacity(a * 0.7),
             AppColors.violet.withOpacity(a * 0.65), Colors.transparent];

      canvas.drawPath(path, Paint()
        ..shader = LinearGradient(colors: colors, stops: const [0.0, 0.35, 0.65, 1.0],
           begin: Alignment.topLeft, end: Alignment.bottomRight)
            .createShader(Rect.fromLTRB(ctr - 100, 0, ctr + 100, H))
        ..blendMode = ui.BlendMode.screen);
    }

    // 3. Diagonal rainbow scan line (very subtle, always on)
    final scanX = (phase * 2.2 % 1.8 - 0.4) * W;
    canvas.drawRect(Rect.fromLTWH(0, 0, W, H), Paint()
      ..shader = LinearGradient(colors: [
        Colors.transparent,
        Colors.white.withOpacity(0.04),
        Colors.transparent,
      ], stops: const [0.0, 0.5, 1.0],
         begin: Alignment.topLeft, end: Alignment.bottomRight,
         transform: const GradientRotation(0.4))
        .createShader(Rect.fromLTRB(scanX - 60, 0, scanX + 60, H))
      ..blendMode = ui.BlendMode.screen);
  }
  @override bool shouldRepaint(_LiquidShimmerPainter old) =>
      old.phase != phase || (old.percentX - percentX).abs() >= 2.0;
}

// ── Chromatic aberration painter — new in v5.5 ───────────
// Paints faint red/blue fringe at card edges as it's dragged,
// like an expensive CRT monitor being tilted.
class _ChromaticAberrationPainter extends CustomPainter {
  final double percentX;
  final Color accentColor;
  _ChromaticAberrationPainter(this.percentX, this.accentColor);

  @override
  void paint(Canvas canvas, Size size) {
    // base=0.04 so it's always faintly visible; swipe boosts it strongly
    final strength = 0.04 + (percentX.abs() / 90).clamp(0.0, 1.0) * 0.96;
    final W = size.width, H = size.height;
    final isRight = percentX > 0;

    // Red/blue chromatic fringe — stronger shift, wider strips
    final rShift = (isRight ? 1.0 : -1.0) * strength * 5.5;
    final bShift = -rShift * 0.7;

    final rPaint = Paint()
      ..color = const Color(0xFFFF2244).withOpacity(strength * 0.38)
      ..blendMode = ui.BlendMode.screen;
    final bPaint = Paint()
      ..color = const Color(0xFF0099FF).withOpacity(strength * 0.28)
      ..blendMode = ui.BlendMode.screen;
    final gPaint = Paint()
      ..color = const Color(0xFF00FF88).withOpacity(strength * 0.08)
      ..blendMode = ui.BlendMode.screen;

    // Shifted edge strips — red
    canvas.save();
    canvas.translate(rShift, 0);
    canvas.drawRect(Rect.fromLTWH(0, 0, W * 0.14, H), rPaint);
    canvas.drawRect(Rect.fromLTWH(W * 0.86, 0, W * 0.14, H), rPaint);
    canvas.restore();

    // Shifted edge strips — blue
    canvas.save();
    canvas.translate(bShift, 0);
    canvas.drawRect(Rect.fromLTWH(0, 0, W * 0.14, H), bPaint);
    canvas.drawRect(Rect.fromLTWH(W * 0.86, 0, W * 0.14, H), bPaint);
    canvas.restore();

    // Green tint on the opposite edge for full RGB split
    canvas.drawRect(
      Rect.fromLTWH(isRight ? W * 0.88 : 0, 0, W * 0.08, H), gPaint);
  }
  // Only repaint when drag position shifts by ≥2 units — avoids per-pixel GPU work.
  @override bool shouldRepaint(_ChromaticAberrationPainter old) =>
      (old.percentX - percentX).abs() >= 2.0 || old.accentColor != accentColor;
}

// ── CRT edge distortion painter ──────────────────────────
class _CRTEdgePainter extends CustomPainter {
  final double percentX;
  final Color color;
  _CRTEdgePainter(this.percentX, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final W = size.width, H = size.height;
    // base strength so scanlines are always faintly visible
    final strength = 0.06 + (percentX.abs() / 90).clamp(0.0, 1.0) * 0.94;
    final edgeW = 8.0 + 20.0 * (strength - 0.06);
    final edgeX = percentX > 0 ? 0.0 : W - edgeW;
    final p = Paint()..blendMode = ui.BlendMode.screen;

    // Phosphor scanlines — 3-row repeat: bright / mid / dark
    for (double y = 0; y < H; y += 4) {
      final band = (y / 4).floor() % 3;
      final a = band == 0 ? 0.28 * strength
               : band == 1 ? 0.12 * strength
               : 0.03 * strength;
      if (a < 0.01) continue;
      p.color = color.withOpacity(a);
      canvas.drawRect(Rect.fromLTWH(edgeX, y, edgeW, 3), p);
    }

    // Full-card subtle horizontal scanline grid (very faint)
    for (double y = 0; y < H; y += 8) {
      canvas.drawLine(
        Offset(0, y), Offset(W, y),
        Paint()
          ..color = Colors.black.withOpacity(0.06)
          ..strokeWidth = 0.8
          ..blendMode = ui.BlendMode.multiply);
    }

    // Bright leading edge glow line
    canvas.drawLine(
      Offset(percentX > 0 ? edgeW : W - edgeW, 0),
      Offset(percentX > 0 ? edgeW : W - edgeW, H),
      Paint()
        ..color = color.withOpacity(0.55 * strength)
        ..strokeWidth = 1.2
        ..blendMode = ui.BlendMode.screen
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4));
  }
  // Only repaint when drag position shifts by ≥2 units.
  @override bool shouldRepaint(_CRTEdgePainter old) =>
      (old.percentX - percentX).abs() >= 2.0 || old.color != color;
}

// ── VIP Wristband Badge ───────────────────────────────────
class _WristbandBadge extends StatelessWidget {
  final String label;
  final Color color;
  final int seed;
  const _WristbandBadge({required this.label, required this.color, required this.seed});

  @override
  Widget build(BuildContext context) {
    final tilt = (math.sin(seed * 7.3) * 0.006).clamp(-0.013, 0.013);
    return Transform.rotate(angle: tilt,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color.withOpacity(0.18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.55), width: 1.2),
          boxShadow: [BoxShadow(color: color.withOpacity(0.28), blurRadius: 10)]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 4, height: 4,
            margin: const EdgeInsets.only(right: 5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.9),
              boxShadow: [BoxShadow(color: color.withOpacity(0.7), blurRadius: 4)])),
          Text(label, style: GoogleFonts.spaceGrotesk(
            fontSize: 11, fontWeight: FontWeight.w800,
            color: color.withOpacity(0.95),
            letterSpacing: 0.8,
            shadows: neonTextGlow(color, intensity: 0.5))),
        ])));
  }
}


// ══ VIBE WIDGET ════════════════════════════════════════════
// Dynamic vibe level badge — replaces HEAT badge.
// Levels: Chill (1-30) · Lit (31-60) · Packed (61-100) · Wild (101-150) · Rogue (150+)
typedef _VibeCfg = ({String label, String desc, Color color});

_VibeCfg _vibeFor(int n) {
  if (n <= 30)  return (label: 'CHILL',  desc: 'Easy to link up',     color: AppColors.cyan);
  if (n <= 60)  return (label: 'LIT',    desc: 'Getting hot in here',  color: const Color(0xFFFF8C00));
  if (n <= 100) return (label: 'PACKED', desc: 'Bodies everywhere',    color: AppColors.nope);
  if (n <= 150) return (label: 'WILD',   desc: 'Anything can happen',  color: AppColors.magenta);
  return         (label: 'ROGUE',        desc: 'Full send mode',        color: AppColors.violet);
}

class VibeWidget extends StatefulWidget {
  final int activeUsers;
  const VibeWidget({super.key, required this.activeUsers});
  @override State<VibeWidget> createState() => _VibeWidgetState();
}

class _VibeWidgetState extends State<VibeWidget> with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  late Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _glow = Tween<double>(begin: 0.45, end: 1.0).animate(
        CurvedAnimation(parent: _pulse, curve: Curves.easeInOutSine));
  }
  @override void dispose() { _pulse.dispose(); super.dispose(); }

  void _showVibeDialog(BuildContext context, _VibeCfg cfg) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF120020),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cfg.color.withOpacity(0.15),
                border: Border.all(color: cfg.color.withOpacity(0.5), width: 1.5),
                boxShadow: neonGlow(cfg.color, intensity: 0.5)),
              child: Icon(Icons.bolt_rounded, color: cfg.color, size: 26)),
            const SizedBox(height: 14),
            Text(cfg.label, style: GoogleFonts.spaceGrotesk(
              fontSize: 22, fontWeight: FontWeight.w900, color: cfg.color,
              letterSpacing: 2.0,
              shadows: neonTextGlow(cfg.color, intensity: 0.8))),
            const SizedBox(height: 8),
            Text(cfg.desc, style: GoogleFonts.spaceGrotesk(
              fontSize: 15, fontWeight: FontWeight.w500,
              color: AppColors.t2, height: 1.4)),
            const SizedBox(height: 6),
            Text('${widget.activeUsers} people here now',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 12, color: cfg.color.withOpacity(0.6))),
          ]))));
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _vibeFor(widget.activeUsers);
    return GestureDetector(
      onTap: () => _showVibeDialog(context, cfg),
      child: AnimatedBuilder(
        animation: _glow,
        builder: (_, __) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: cfg.color.withOpacity(0.10 + 0.04 * _glow.value),
            border: Border.all(color: cfg.color.withOpacity(0.45), width: 1),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(
              color: cfg.color.withOpacity(0.28 * _glow.value),
              blurRadius: 14)]),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(cfg.label, style: GoogleFonts.spaceGrotesk(
              fontSize: 12, fontWeight: FontWeight.w900, color: cfg.color,
              letterSpacing: 1.1,
              shadows: neonTextGlow(cfg.color, intensity: _glow.value * 0.6))),
            const SizedBox(width: 5),
            Container(width: 3, height: 3,
              decoration: BoxDecoration(
                color: cfg.color.withOpacity(0.65), shape: BoxShape.circle)),
            const SizedBox(width: 5),
            Text('${widget.activeUsers}', style: GoogleFonts.spaceGrotesk(
              fontSize: 12, fontWeight: FontWeight.w700,
              color: cfg.color.withOpacity(0.85))),
          ]))));
  }
}

// ══ REMAINING WIDGETS (unchanged from v5 except jittered tracking) ══

class HeatBadge extends StatefulWidget {
  final int value;
  const HeatBadge({super.key, required this.value});
  @override State<HeatBadge> createState() => _HeatBadgeState();
}
class _HeatBadgeState extends State<HeatBadge> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1270))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.75, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutSine));
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _pulse,
    builder: (_, __) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1A0008),
        border: Border.all(color: AppColors.nope.withOpacity(0.6 * _pulse.value), width: 1.2),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(
          color: AppColors.nope.withOpacity(0.3 * _pulse.value),
          blurRadius: 12 * _pulse.value)]),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.local_fire_department_rounded, color: AppColors.nope, size: 15),
        const SizedBox(width: 4),
        Text('HEAT', style: GoogleFonts.spaceGrotesk(
          fontSize: 11, fontWeight: FontWeight.w800,
          color: AppColors.nope, letterSpacing: 1.2)),
        if (widget.value > 0) ...[
          const SizedBox(width: 4),
          Container(width: 5, height: 5, decoration: BoxDecoration(
            color: AppColors.nope.withOpacity(0.5), shape: BoxShape.circle)),
        ],
      ])));
}

class PingCountBadge extends StatelessWidget {
  final int count;
  const PingCountBadge({super.key, required this.count});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.violet.withOpacity(0.15),
      border: Border.all(color: AppColors.violet.withOpacity(0.5), width: 1),
      borderRadius: BorderRadius.circular(20),
      boxShadow: neonGlow(AppColors.violet, intensity: 0.38)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.bolt_rounded, color: AppColors.violet, size: 15),
      const SizedBox(width: 3),
      Text('$count', style: GoogleFonts.spaceGrotesk(
        fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.violet)),
    ]));
}

class VenuePill extends StatefulWidget {
  const VenuePill({super.key});
  @override State<VenuePill> createState() => _VenuePillState();
}
class _VenuePillState extends State<VenuePill> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _p;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1430))
      ..repeat(reverse: true);
    _p = Tween<double>(begin: 0.3, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _p,
    builder: (_, __) => ClipRRect(borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(30),
            border: Border.all(color: AppColors.green.withOpacity(0.4 * _p.value), width: 1)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(
              color: AppColors.green.withOpacity(_p.value), shape: BoxShape.circle,
              boxShadow: [BoxShadow(
                color: AppColors.green.withOpacity(0.8 * _p.value), blurRadius: 8)])),
            const SizedBox(width: 9),
            Text('VOID Nightclub  ·  312 inside',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 13, fontWeight: FontWeight.w500,
                color: Colors.white.withOpacity(0.7), letterSpacing: 0.3)),
          ])))));
}

class GradientButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  final double height;
  final Gradient? gradient;
  final Color? glowColor;
  const GradientButton({super.key, required this.label, required this.onPressed,
    this.height = 58, this.gradient, this.glowColor});
  @override State<GradientButton> createState() => _GradientButtonState();
}
class _GradientButtonState extends State<GradientButton> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    _scale = Tween<double>(begin: 1.0, end: 0.96).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final g = widget.gradient ?? const LinearGradient(
      colors: [Color(0xFF00F0FF), Color(0xFF9D00FF)],
      begin: Alignment.centerLeft, end: Alignment.centerRight);
    final glow = widget.glowColor ?? AppColors.cyan;
    return GestureDetector(
      onTapDown: (_) { HapticFeedback.mediumImpact(); _ctrl.forward(); },
      onTapUp: (_) { _ctrl.reverse(); widget.onPressed(); },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) => Transform.scale(scale: _scale.value, child: child),
        child: Container(
          height: widget.height, width: double.infinity,
          decoration: BoxDecoration(
            gradient: g, borderRadius: BorderRadius.circular(widget.height / 2),
            boxShadow: neonGlow(glow, intensity: 0.6)),
          child: Center(child: Text(widget.label, style: GoogleFonts.spaceGrotesk(
            fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white,
            letterSpacing: 0.3))))));
  }
}

class GhostButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  const GhostButton({super.key, required this.label, required this.onPressed});
  @override State<GhostButton> createState() => _GhostButtonState();
}
class _GhostButtonState extends State<GhostButton> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    _scale = Tween<double>(begin: 1.0, end: 0.97).animate(_ctrl);
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => _ctrl.forward(),
    onTapUp: (_) { _ctrl.reverse(); widget.onPressed(); },
    onTapCancel: () => _ctrl.reverse(),
    child: AnimatedBuilder(animation: _scale,
      builder: (_, child) => Transform.scale(scale: _scale.value, child: child),
      child: Container(
        height: 52, width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withOpacity(0.18), width: 1.2),
          color: Colors.white.withOpacity(0.06)),
        child: Center(child: Text(widget.label, style: GoogleFonts.spaceGrotesk(
          fontSize: 14, fontWeight: FontWeight.w600,
          color: Colors.white.withOpacity(0.65)))))));
}

class TagChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color? color;
  final bool small;
  const TagChip({super.key, required this.label, this.selected = false,
    this.onTap, this.color, this.small = false});
  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.cyan;
    return GestureDetector(onTap: onTap,
      child: AnimatedContainer(duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: small ? 10 : 14, vertical: small ? 5 : 8),
        decoration: BoxDecoration(
          color: selected ? c.withOpacity(0.18) : Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? c.withOpacity(0.7) : Colors.white.withOpacity(0.12),
            width: selected ? 1.2 : 1),
          boxShadow: selected ? neonGlow(c, intensity: 0.35) : null),
        child: Text(label, style: GoogleFonts.spaceGrotesk(
          fontSize: small ? 11 : 13, fontWeight: FontWeight.w600,
          color: selected ? c : Colors.white.withOpacity(0.7),
          shadows: selected ? neonTextGlow(c, intensity: 0.5) : null))));
  }
}

class MicroTapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const MicroTapScale({super.key, required this.child, this.onTap, this.scale = 0.94});
  @override State<MicroTapScale> createState() => _MicroTapScaleState();
}
class _MicroTapScaleState extends State<MicroTapScale> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    _anim = Tween<double>(begin: 1.0, end: widget.scale).animate(_ctrl);
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => _ctrl.forward(),
    onTapUp: (_) { _ctrl.reverse(); widget.onTap?.call(); },
    onTapCancel: () => _ctrl.reverse(),
    child: AnimatedBuilder(animation: _anim,
      builder: (_, child) => Transform.scale(scale: _anim.value, child: child),
      child: widget.child));
}

class CardEntranceAnimation extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration delay;
  const CardEntranceAnimation({super.key, required this.child,
    this.index = 0, this.delay = Duration.zero});
  @override State<CardEntranceAnimation> createState() => _CardEntranceAnimationState();
}
class _CardEntranceAnimationState extends State<CardEntranceAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;
  @override
  void initState() {
    super.initState();
    final delay = widget.delay + Duration(milliseconds: widget.index * 70);
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fade  = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.10), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    Future.delayed(delay, () { if (mounted) _ctrl.forward(); });
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => FadeTransition(opacity: _fade,
    child: SlideTransition(position: _slide, child: widget.child));
}

class ProfileAvatar extends StatelessWidget {
  final String initial;
  final double size;
  final bool glow;
  const ProfileAvatar({super.key, required this.initial, this.size = 52, this.glow = false});
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        colors: [AppColors.cyan, AppColors.violet],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
      boxShadow: glow ? neonGlow(AppColors.cyan, intensity: 0.6) : null),
    padding: const EdgeInsets.all(2.5),
    child: Container(
      decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.surface),
      alignment: Alignment.center,
      child: Text(initial, style: GoogleFonts.spaceGrotesk(
        fontSize: size * 0.36, fontWeight: FontWeight.w700, color: AppColors.cyan))));
}

class GlassNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const GlassNavBar({super.key, required this.currentIndex, required this.onTap});

  static const _items = [
    (Icons.explore_outlined,       Icons.explore_rounded,       'Discover'),
    (Icons.bolt_outlined,          Icons.bolt_rounded,          'Pings'),
    (Icons.person_outline_rounded, Icons.person_rounded,        'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).padding.bottom + 8),
      child: Container(
        height: 68,
        decoration: BoxDecoration(
          color: const Color(0xFF130023), borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withOpacity(0.12), width: 1)),
        child: Row(
              children: List.generate(_items.length, (i) {
                final active = currentIndex == i;
                final item   = _items[i];
                final glowInt = jitteredIntensity(i + 10, 0.28);
                return Expanded(child: MicroTapScale(
                  onTap: () { HapticFeedback.selectionClick(); onTap(i); },
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      // Left-biased padding — asymmetric by design
                      padding: EdgeInsets.fromLTRB(active ? 7 : 8, 8, 8, 8),
                      decoration: BoxDecoration(
                        color: active ? AppColors.magenta.withOpacity(0.18) : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: active ? neonGlow(AppColors.magenta, intensity: glowInt) : null),
                      child: Icon(active ? item.$2 : item.$1, size: 22,
                        color: active ? AppColors.magenta : Colors.white.withOpacity(0.35))),
                    const SizedBox(height: 2),
                    Text(item.$3, style: GoogleFonts.spaceGrotesk(
                      fontSize: 10,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? AppColors.magenta : Colors.white.withOpacity(0.35),
                      letterSpacing: jitteredTracking(i + 20, 0.3),
                      shadows: active ? neonTextGlow(AppColors.magenta, intensity: 0.5) : null)),
                  ])));
              }))));
  }
}

class MatchCelebrationOverlay extends StatefulWidget {
  final String profileName, profileInitial;
  final VoidCallback onChat, onDismiss;
  const MatchCelebrationOverlay({super.key, required this.profileName,
    required this.profileInitial, required this.onChat, required this.onDismiss});
  @override State<MatchCelebrationOverlay> createState() => _MatchCelebrationOverlayState();
}
class _MatchCelebrationOverlayState extends State<MatchCelebrationOverlay>
    with TickerProviderStateMixin {
  late AnimationController _heartCtrl, _bgCtrl;
  late Animation<double> _heartScale, _bgGlow;
  @override
  void initState() {
    super.initState();
    _heartCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    // Do NOT use CurvedAnimation with easeOutBack — it overshoots 1.0 and
    // breaks TweenSequence's t∈[0,1] assertion.
    _heartScale = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.3), weight: 60),
      TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 40),
    ]).animate(_heartCtrl);
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1620))
      ..repeat(reverse: true);
    _bgGlow = Tween<double>(begin: 0.5, end: 1.0).animate(_bgCtrl);
    _heartCtrl.forward();
  }
  @override void dispose() { _heartCtrl.dispose(); _bgCtrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Material(color: Colors.black.withOpacity(0.92),
      child: AnimatedBuilder(
        animation: Listenable.merge([_heartCtrl, _bgCtrl]),
        builder: (_, __) => Stack(children: [
          Positioned.fill(child: Center(child: Container(width: 400, height: 400,
            decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
              BoxShadow(color: AppColors.magenta.withOpacity(0.3 * _bgGlow.value),
                  blurRadius: 200, spreadRadius: 20),
              BoxShadow(color: AppColors.violet.withOpacity(0.2 * _bgGlow.value),
                  blurRadius: 300, spreadRadius: 40),
            ])))),
          Positioned.fill(child: CustomPaint(
            painter: _MatchParticlesPainter(_bgCtrl.value))),
          Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Transform.scale(scale: _heartScale.value,
                child: Container(width: 120, height: 120,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppColors.cyan, AppColors.magenta],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                    boxShadow: neonGlow(AppColors.magenta, intensity: _bgGlow.value * 1.2)),
                  child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 64))),
              const SizedBox(height: 28),
              Text("IT'S A PING!", style: GoogleFonts.spaceGrotesk(
                fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white,
                shadows: neonTextGlow(AppColors.cyan),
                letterSpacing: jitteredTracking(99, 2.0))),
              const SizedBox(height: 10),
              Text('You and ${widget.profileName} pinged each other!',
                style: GoogleFonts.spaceGrotesk(fontSize: 16, color: AppColors.t2),
                textAlign: TextAlign.center),
              const SizedBox(height: 36),
              Row(children: [
                const Expanded(child: ProfileAvatar(initial: 'Y', size: 72, glow: true)),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Icon(Icons.bolt_rounded, color: AppColors.magenta, size: 40,
                    shadows: neonTextGlow(AppColors.magenta).cast<Shadow>().toList())),
                Expanded(child: ProfileAvatar(initial: widget.profileInitial, size: 72, glow: true)),
              ]),
              const SizedBox(height: 40),
              GradientButton(label: 'Open Chat', onPressed: widget.onChat),
              const SizedBox(height: 12),
              GhostButton(label: 'Keep scanning', onPressed: widget.onDismiss),
            ]))),
        ])));
  }
}

// Draws match celebration particles directly on canvas — no widget allocation per frame
class _MatchParticlesPainter extends CustomPainter {
  final double t;
  _MatchParticlesPainter(this.t);

  static final _rng = math.Random(77);
  // Pre-computed per-particle data: [angle, radius, size, colorIdx]
  static final _data = List.generate(20, (i) {
    final angle = (i / 20) * math.pi * 2;
    final r = 80.0 + _rng.nextDouble() * 120;
    final sz = 2.0 + _rng.nextDouble() * 5;
    return (angle: angle, r: r, sz: sz, ci: i % 3);
  });

  static const _colors = [AppColors.cyan, AppColors.magenta, AppColors.gold];

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final paint = Paint()..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4);
    for (final p in _data) {
      final pulse = math.sin(t * math.pi * 2 + _data.indexOf(p) * 0.6);
      final a = (0.3 + 0.7 * ((pulse + 1) / 2)).clamp(0.0, 1.0);
      final x = cx + math.cos(p.angle) * p.r;
      final y = cy + math.sin(p.angle) * p.r;
      paint.color = _colors[p.ci].withValues(alpha: a * 0.9);
      canvas.drawCircle(Offset(x, y), p.sz / 2, paint);
    }
  }

  @override
  bool shouldRepaint(_MatchParticlesPainter old) => old.t != t;
}

class NeonDivider extends StatelessWidget {
  final Color color;
  const NeonDivider({super.key, this.color = AppColors.cyan});
  @override
  Widget build(BuildContext context) => Container(height: 1,
    decoration: BoxDecoration(gradient: LinearGradient(colors: [
      Colors.transparent, color.withOpacity(0.5),
      color.withOpacity(0.5), Colors.transparent])));
}

class StatCard extends StatelessWidget {
  final String value, label;
  const StatCard({super.key, required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Expanded(child: Column(children: [
    ShaderMask(
      shaderCallback: (b) => const LinearGradient(
        colors: [AppColors.cyan, AppColors.magenta]).createShader(b),
      child: Text(value, style: GoogleFonts.spaceGrotesk(
        fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white,
        letterSpacing: jitteredTracking(value.hashCode, 0.0)))),
    const SizedBox(height: 2),
    Text(label, style: GoogleFonts.spaceGrotesk(
      fontSize: 11, color: AppColors.t3, fontWeight: FontWeight.w500)),
  ]));
}

class StepProgressBar extends StatelessWidget {
  final int step, total;
  const StepProgressBar({super.key, required this.step, required this.total});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Stack(children: [
      Container(height: 2, decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(2))),
      AnimatedContainer(
        duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic,
        height: 2,
        width: MediaQuery.of(context).size.width * (step / total) * 0.75,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppColors.cyan, AppColors.magenta]),
          borderRadius: BorderRadius.circular(2),
          boxShadow: neonGlow(AppColors.cyan, intensity: 0.6))),
    ]),
    const SizedBox(height: 6),
    Text('Step $step of $total', style: GoogleFonts.spaceGrotesk(
      fontSize: 11, color: AppColors.t3, fontWeight: FontWeight.w500)),
  ]);
}

class GenderPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const GenderPill({super.key, required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) => MicroTapScale(onTap: onTap,
    child: AnimatedContainer(duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        gradient: selected ? const LinearGradient(
          colors: [AppColors.cyan, AppColors.violet],
          begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
        color: selected ? null : Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: selected ? Colors.transparent : Colors.white.withOpacity(0.12)),
        boxShadow: selected ? neonGlow(AppColors.cyan, intensity: 0.3) : null),
      child: Text(label, style: GoogleFonts.spaceGrotesk(
        fontSize: 13, fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.t2))));
}

class SectionHeader extends StatelessWidget {
  final String title;
  const SectionHeader({super.key, required this.title});
  @override
  Widget build(BuildContext context) => Text(title.toUpperCase(),
    style: GoogleFonts.spaceGrotesk(
      fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.t3,
      letterSpacing: jitteredTracking(title.hashCode, 1.5)));
}

// ══ APP TEXT FIELD ════════════════════════════════════════
class AppTextField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;

  const AppTextField({
    super.key,
    required this.label,
    required this.hint,
    this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.spaceGrotesk(
          fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.t2,
          letterSpacing: 0.4)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          style: GoogleFonts.spaceGrotesk(fontSize: 15, color: AppColors.t1),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.spaceGrotesk(fontSize: 15, color: AppColors.t3),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: AppColors.card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.border)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.cyan, width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }
}

// ══ SIGNUP PROGRESS BAR ══════════════════════════════════
class SignupProgressBar extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  const SignupProgressBar({super.key, required this.currentStep, required this.totalSteps});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(totalSteps, (i) {
        final done = i < currentStep;
        final active = i == currentStep - 1;
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: i < totalSteps - 1 ? 4 : 0),
            height: 4,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: done || active
                  ? AppColors.magenta
                  : AppColors.border,
            ),
          ),
        );
      }),
    );
  }
}
