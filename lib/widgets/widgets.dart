import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

// ─────────────────────────────────────────────────────────────
//  CLUBPING — SHARED WIDGETS
// ─────────────────────────────────────────────────────────────

// ══════════════════════════════════════════════════════════
//  NEON LOGO — Pacifico with multi-layer neon shadows
// ══════════════════════════════════════════════════════════
class NeonLogo extends StatelessWidget {
  final double fontSize;
  final bool dark; // ignored — kept for compat

  const NeonLogo({super.key, this.fontSize = 48, this.dark = true});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(children: [
        TextSpan(
          text: 'Club',
          style: GoogleFonts.pacifico(
            fontSize: fontSize,
            color: Colors.white,
            shadows: const [
              Shadow(color: Color(0xFFFF3D81), blurRadius: 4),
              Shadow(color: Color(0xFFFF3D81), blurRadius: 14),
              Shadow(color: Color(0xFFFF6BA0), blurRadius: 30),
              Shadow(color: Color(0xFFFF90B8), blurRadius: 60),
            ],
          ),
        ),
        TextSpan(
          text: 'Ping',
          style: GoogleFonts.pacifico(
            fontSize: fontSize * 0.9,
            color: Colors.white,
            shadows: const [
              Shadow(color: Color(0xFF7B61FF), blurRadius: 4),
              Shadow(color: Color(0xFF7B61FF), blurRadius: 14),
              Shadow(color: Color(0xFF9A85FF), blurRadius: 30),
              Shadow(color: Color(0xFFBBAEFF), blurRadius: 60),
            ],
          ),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  GRADIENT BUTTON — press scale + haptic + neon glow
// ══════════════════════════════════════════════════════════
class GradientButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  final double? width;
  final double height;
  final Widget? icon;

  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.width,
    this.height = 58,
    this.icon,
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 110));
    _scale = Tween<double>(begin: 1.0, end: 0.96)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) { HapticFeedback.lightImpact(); _ctrl.forward(); },
      onTapUp: (_) { _ctrl.reverse(); widget.onPressed(); },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) => Transform.scale(scale: _scale.value, child: child),
        child: Container(
          width: widget.width ?? double.infinity,
          height: widget.height,
          decoration: BoxDecoration(
            gradient: brandGradient,
            borderRadius: BorderRadius.circular(22),
            boxShadow: neonGlow(AppColors.primary, intensity: 0.7),
          ),
          child: Stack(children: [
            // Glass sheen
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.white.withValues(alpha: 0.18), Colors.transparent],
                  ),
                ),
              ),
            ),
            Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (widget.icon != null) ...[widget.icon!, const SizedBox(width: 8)],
                Text(
                  widget.label,
                  style: GoogleFonts.outfit(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  GHOST BUTTON — translucent outline button
// ══════════════════════════════════════════════════════════
class GhostButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;

  const GhostButton({super.key, required this.label, required this.onPressed});

  @override
  State<GhostButton> createState() => _GhostButtonState();
}

class _GhostButtonState extends State<GhostButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 110));
    _scale = Tween<double>(begin: 1.0, end: 0.97).animate(_ctrl);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) { _ctrl.reverse(); widget.onPressed(); },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) => Transform.scale(scale: _scale.value, child: child),
        child: Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 1.5),
            borderRadius: BorderRadius.circular(22),
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: GoogleFonts.dmSans(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppColors.t2,
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  GLASS CARD — glassmorphism container
// ══════════════════════════════════════════════════════════
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final Color? borderColor;
  final bool glow;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 20,
    this.borderColor,
    this.glow = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor ?? AppColors.border2, width: 1),
        boxShadow: glow ? neonGlow(AppColors.primary, intensity: 0.25) : cardShadow,
      ),
      child: child,
    );
  }
}

// ══════════════════════════════════════════════════════════
//  SOFT CARD — backward-compat alias for GlassCard
// ══════════════════════════════════════════════════════════
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final Color? color;

  const SoftCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 20,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color ?? AppColors.card,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.border2, width: 1),
        boxShadow: cardShadow,
      ),
      child: child,
    );
  }
}

// ══════════════════════════════════════════════════════════
//  OUTLINE BUTTON — backward compat
// ══════════════════════════════════════════════════════════
class OutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const OutlineButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GhostButton(label: label, onPressed: onPressed);
  }
}

// ══════════════════════════════════════════════════════════
//  TAG CHIP — personality / vibe tag
// ══════════════════════════════════════════════════════════
class TagChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool small;

  const TagChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: small ? 10 : 14,
          vertical: small ? 4 : 8,
        ),
        decoration: BoxDecoration(
          gradient: selected ? brandGradient : null,
          color: selected ? null : AppColors.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? Colors.transparent : AppColors.primary.withValues(alpha: 0.35),
            width: 1.2,
          ),
          boxShadow: selected ? neonGlow(AppColors.primary, intensity: 0.4) : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: small ? 11 : 13,
            fontWeight: FontWeight.w500,
            color: selected ? Colors.white : AppColors.primary.withValues(alpha: 0.9),
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  SIGNUP PROGRESS BAR
// ══════════════════════════════════════════════════════════
class SignupProgressBar extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const SignupProgressBar({
    super.key,
    required this.currentStep,
    required this.totalSteps,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(children: [
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.border2,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            height: 3,
            width: MediaQuery.of(context).size.width * (currentStep / totalSteps) * 0.72,
            decoration: BoxDecoration(
              gradient: brandGradient,
              borderRadius: BorderRadius.circular(2),
              boxShadow: neonGlow(AppColors.primary, intensity: 0.5),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Text(
          'Step $currentStep of $totalSteps',
          style: GoogleFonts.dmSans(
            fontSize: 11, color: AppColors.t3, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════
//  VENUE PILL — animated live indicator
// ══════════════════════════════════════════════════════════
class VenuePill extends StatefulWidget {
  const VenuePill({super.key});

  @override
  State<VenuePill> createState() => _VenuePillState();
}

class _VenuePillState extends State<VenuePill>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.3, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.28), width: 1),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        AnimatedBuilder(
          animation: _pulse,
          builder: (_, __) => Container(
            width: 7, height: 7,
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: _pulse.value),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondary.withValues(alpha: _pulse.value * 0.7),
                  blurRadius: 8, spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'VOID Nightclub  ·  312 inside',
          style: GoogleFonts.dmSans(
            fontSize: 13, fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  STYLED TEXT FIELD
// ══════════════════════════════════════════════════════════
class AppTextField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;

  const AppTextField({
    super.key,
    required this.label,
    required this.hint,
    this.controller,
    this.keyboardType,
    this.maxLines = 1,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 12, fontWeight: FontWeight.w700,
            color: AppColors.t3, letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          obscureText: obscureText,
          validator: validator,
          style: GoogleFonts.dmSans(fontSize: 15, color: AppColors.t1),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════
//  GLASSMORPHISM CARD — frosted-glass effect
// ══════════════════════════════════════════════════════════
class GlassmorphismCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsets padding;
  final double blurSigma;
  final Color? tint;
  final Color? borderColor;

  const GlassmorphismCard({
    super.key,
    required this.child,
    this.borderRadius = 20.0,
    this.padding = const EdgeInsets.all(16.0),
    this.blurSigma = 12.0,
    this.tint,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final bg = tint ?? Colors.white.withValues(alpha: 0.08);
    final border = borderColor ?? AppColors.border2;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: border, width: 1.5),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  FLOATING PARTICLES PAINTER (legacy, kept for compat)
// ══════════════════════════════════════════════════════════
class FloatingParticlesPainter extends CustomPainter {
  final Animation<double> animation;
  final int particleCount;
  final Color color;

  static final List<_FPData> _particles = List.generate(80, (i) {
    final rng = Random(i * 31 + 7);
    return _FPData(
      x: rng.nextDouble(), y: rng.nextDouble(),
      r: 1.0 + rng.nextDouble() * 2.5,
      speed: 0.006 + rng.nextDouble() * 0.018,
      phase: rng.nextDouble(),
    );
  });

  const FloatingParticlesPainter(
    this.animation, {
    this.particleCount = 50,
    this.color = AppColors.glowCyan,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final count = particleCount.clamp(0, _particles.length);
    for (int i = 0; i < count; i++) {
      final p = _particles[i];
      final dy = (t * p.speed * 8 + p.phase) % 1.0;
      final x  = p.x * size.width;
      final y  = ((p.y + dy * 0.3) % 1.0) * size.height;
      final opacity = (0.25 + (sin(t * 6 + p.phase * pi) * 0.15)).clamp(0.0, 0.5);
      canvas.drawCircle(
        Offset(x, y), p.r,
        Paint()
          ..color = color.withValues(alpha: opacity)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, p.r * 1.4),
      );
    }
  }

  @override
  bool shouldRepaint(FloatingParticlesPainter old) =>
      old.animation.value != animation.value;
}

class _FPData {
  final double x, y, r, speed, phase;
  const _FPData({required this.x, required this.y, required this.r,
      required this.speed, required this.phase});
}

// ══════════════════════════════════════════════════════════
//  MicroTapScale — subtle press-down scale animation
// ══════════════════════════════════════════════════════════
class MicroTapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  const MicroTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.94,
  });

  @override
  State<MicroTapScale> createState() => _MicroTapScaleState();
}

class _MicroTapScaleState extends State<MicroTapScale>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
    _anim = Tween<double>(begin: 1.0, end: widget.scale)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onTap?.call();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, child) => Transform.scale(scale: _anim.value, child: child),
        child: widget.child,
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  CardEntranceAnimation — staggered fade + slide up
// ══════════════════════════════════════════════════════════
class CardEntranceAnimation extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration delay;

  const CardEntranceAnimation({
    super.key,
    required this.child,
    this.index = 0,
    this.delay = Duration.zero,
  });

  @override
  State<CardEntranceAnimation> createState() => _CardEntranceAnimationState();
}

class _CardEntranceAnimationState extends State<CardEntranceAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    final delay = widget.delay + Duration(milliseconds: widget.index * 60);
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));

    Future.delayed(delay, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
