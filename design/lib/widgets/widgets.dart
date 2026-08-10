import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

// ─────────────────────────────────────────────────────────
//  CLUBPING v3 — REUSABLE WIDGETS
//  Includes: NeonLogo, GradientButton, GlassCard,
//  TagChip, StatusTag, VenuePill, StepProgressBar,
//  ProfileAvatar, GlassNavBar, MatchCelebrationOverlay,
//  ClubStatusBadge, MicroTapScale, CardEntranceAnimation,
//  NeonDivider, StatCard, SectionHeader
// ─────────────────────────────────────────────────────────

// ══════════════════════════════════════════════════════════
//  1. NEON LOGO  — Pacifico + multi-layer text shadows
// ══════════════════════════════════════════════════════════
class NeonLogo extends StatelessWidget {
  final double fontSize;
  const NeonLogo({super.key, this.fontSize = 48});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(children: [
        TextSpan(
          text: 'Club',
          style: GoogleFonts.pacifico(
            fontSize: fontSize, color: Colors.white,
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
            fontSize: fontSize * 0.9, color: Colors.white,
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

class NeonLogoSmall extends StatelessWidget {
  const NeonLogoSmall({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'ClubPing',
      style: GoogleFonts.pacifico(
        fontSize: 22, color: Colors.white,
        shadows: const [
          Shadow(color: Color(0xFFFF3D81), blurRadius: 8),
          Shadow(color: Color(0xFF7B61FF), blurRadius: 22),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  2. GRADIENT BUTTON — press scale + haptic + glow
// ══════════════════════════════════════════════════════════
class GradientButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  final double height;
  final Widget? icon;

  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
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
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 110));
    _scale = Tween<double>(begin: 1.0, end: 0.96)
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
      onTapDown: (_) {
        HapticFeedback.lightImpact();
        _ctrl.forward();
      },
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onPressed();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: Container(
          width: double.infinity,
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
                    colors: [
                      Colors.white.withValues(alpha: 0.18),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (widget.icon != null) ...[
                  widget.icon!,
                  const SizedBox(width: 8),
                ],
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

// ── Ghost / outline button ─────────────────────────────────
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
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 110));
    _scale = Tween<double>(begin: 1.0, end: 0.97).animate(_ctrl);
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
        widget.onPressed();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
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
//  3. MICRO TAP SCALE — wrap any widget for press animation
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
//  4. CARD ENTRANCE ANIMATION — staggered fade + slide up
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

// ══════════════════════════════════════════════════════════
//  5. GLASS CARD — glassmorphism container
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
        color: AppColors.card.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
            color: borderColor ?? AppColors.border, width: 1),
        boxShadow:
            glow ? neonGlow(AppColors.primary, intensity: 0.25) : cardShadow,
      ),
      child: child,
    );
  }
}

// ══════════════════════════════════════════════════════════
//  6. TAG CHIP — personality / vibe tag
// ══════════════════════════════════════════════════════════
class TagChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color? color;
  final bool small;

  const TagChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.color,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return MicroTapScale(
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
          color: selected ? null : c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? Colors.transparent : c.withValues(alpha: 0.35),
            width: 1.2,
          ),
          boxShadow: selected ? neonGlow(c, intensity: 0.4) : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: small ? 11 : 13,
            fontWeight: FontWeight.w500,
            color: selected ? Colors.white : c.withValues(alpha: 0.9),
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════




// ── Simple StatusTag (static version for lists) ────────────
class StatusTag extends StatelessWidget {
  final String label;
  final Color color;

  const StatusTag({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 8)
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 5, height: 5,
          margin: const EdgeInsets.only(right: 5),
          decoration: BoxDecoration(
            shape: BoxShape.circle, color: color,
            boxShadow: [BoxShadow(color: color.withValues(alpha: 0.8), blurRadius: 4)],
          ),
        ),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 11, fontWeight: FontWeight.w600,
            color: color, letterSpacing: 0.5,
          ),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  8. VENUE PILL — animated live indicator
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
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.3, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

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
//  9. STEP PROGRESS BAR
// ══════════════════════════════════════════════════════════
class StepProgressBar extends StatelessWidget {
  final int step, total;

  const StepProgressBar({super.key, required this.step, required this.total});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Stack(children: [
        Container(
          height: 3,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          height: 3,
          width: MediaQuery.of(context).size.width * (step / total) * 0.75,
          decoration: BoxDecoration(
            gradient: brandGradient,
            borderRadius: BorderRadius.circular(2),
            boxShadow: neonGlow(AppColors.primary, intensity: 0.5),
          ),
        ),
      ]),
      const SizedBox(height: 6),
      Text(
        'Step $step of $total',
        style: GoogleFonts.dmSans(
          fontSize: 11, color: AppColors.t3, fontWeight: FontWeight.w500),
      ),
    ]);
  }
}

// ══════════════════════════════════════════════════════════
//  10. PROFILE AVATAR — gradient ring + optional glow
// ══════════════════════════════════════════════════════════
class ProfileAvatar extends StatelessWidget {
  final String initial;
  final double size;
  final bool glow;

  const ProfileAvatar({
    super.key, required this.initial, this.size = 52, this.glow = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: brandGradient,
        boxShadow: glow ? neonGlow(AppColors.primary, intensity: 0.65) : null,
      ),
      padding: const EdgeInsets.all(2.5),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle, color: AppColors.card),
        alignment: Alignment.center,
        child: Text(
          initial,
          style: GoogleFonts.outfit(
            fontSize: size * 0.36,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  11. FLOATING GLASS NAV BAR
// ══════════════════════════════════════════════════════════
class GlassNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const GlassNavBar({
    super.key, required this.currentIndex, required this.onTap});

  static const _items = [
    (Icons.explore_outlined, Icons.explore_rounded, 'Discover'),
    (Icons.bolt_outlined, Icons.bolt_rounded, 'Ping'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, MediaQuery.of(context).padding.bottom + 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Container(
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.card.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.border2, width: 1),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.14),
                blurRadius: 20, offset: const Offset(0, -4)),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 30, offset: const Offset(0, 8)),
            ],
          ),
          child: Row(
            children: List.generate(_items.length, (i) {
              final active = currentIndex == i;
              final item = _items[i];
              return Expanded(
                child: MicroTapScale(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onTap(i);
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primary.withValues(alpha: 0.18)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: active
                              ? neonGlow(AppColors.primary, intensity: 0.35)
                              : null,
                        ),
                        child: Icon(
                          active ? item.$2 : item.$1,
                          size: 24,
                          color: active ? AppColors.primary : AppColors.t3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 250),
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: active ? AppColors.primary : AppColors.t3,
                        ),
                        child: Text(item.$3),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  12. MATCH CELEBRATION OVERLAY
//      Heart pop + sparkles + neon bg glow
// ══════════════════════════════════════════════════════════
class MatchCelebrationOverlay extends StatefulWidget {
  final String profileName;
  final String profileInitial;
  final VoidCallback onChat;
  final VoidCallback onDismiss;

  const MatchCelebrationOverlay({
    super.key,
    required this.profileName,
    required this.profileInitial,
    required this.onChat,
    required this.onDismiss,
  });

  @override
  State<MatchCelebrationOverlay> createState() =>
      _MatchCelebrationOverlayState();
}

class _MatchCelebrationOverlayState extends State<MatchCelebrationOverlay>
    with TickerProviderStateMixin {
  late AnimationController _heartCtrl;
  late AnimationController _bgCtrl;
  late AnimationController _contentCtrl;
  late Animation<double> _heartScale;
  late Animation<double> _bgGlow;
  late Animation<double> _contentFade;
  late Animation<Offset> _contentSlide;

  @override
  void initState() {
    super.initState();

    // Heart pop animation
    _heartCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 650));
    _heartScale = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.25), weight: 60),
      TweenSequenceItem(tween: Tween(begin: 1.25, end: 1.0), weight: 40),
    ]).animate(
        CurvedAnimation(parent: _heartCtrl, curve: Curves.easeOutBack));

    // Background glow pulse
    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _bgGlow = Tween<double>(begin: 0.4, end: 1.0)
        .animate(CurvedAnimation(parent: _bgCtrl, curve: Curves.easeInOut));

    // Content entrance
    _contentCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _contentFade = CurvedAnimation(
        parent: _contentCtrl,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOut));
    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _contentCtrl, curve: Curves.easeOutCubic));

    _heartCtrl.forward();
    Future.delayed(const Duration(milliseconds: 200),
        () => _contentCtrl.forward());
  }

  @override
  void dispose() {
    _heartCtrl.dispose();
    _bgCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Material(
      color: Colors.black.withValues(alpha: 0.90),
      child: AnimatedBuilder(
        animation: Listenable.merge([_heartCtrl, _bgCtrl, _contentCtrl]),
        builder: (_, __) => Stack(children: [
          // Radial bg glow
          Positioned.fill(
            child: Center(
              child: Container(
                width: 360, height: 360,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondary.withValues(alpha: 0.25 * _bgGlow.value),
                      blurRadius: 140, spreadRadius: 30),
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.20 * _bgGlow.value),
                      blurRadius: 220, spreadRadius: 60),
                  ],
                ),
              ),
            ),
          ),

          // Sparkles
          ..._buildSparkles(size),

          // Main content
          Center(
            child: FadeTransition(
              opacity: _contentFade,
              child: SlideTransition(
                position: _contentSlide,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 36),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    // Heart
                    Transform.scale(
                      scale: _heartScale.value,
                      child: Container(
                        width: 120, height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: brandGradientVert,
                          boxShadow: neonGlow(AppColors.secondary,
                              intensity: _bgGlow.value * 1.2),
                        ),
                        child: const Icon(
                          Icons.favorite_rounded,
                          color: Colors.white, size: 60),
                      ),
                    ),
                    const SizedBox(height: 28),

                    Text(
                      "It's a Ping!",
                      style: GoogleFonts.outfit(
                        fontSize: 36, fontWeight: FontWeight.w800,
                        color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'You and ${widget.profileName} both pinged each other!',
                      style: GoogleFonts.dmSans(
                        fontSize: 16, color: AppColors.t2, height: 1.55),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),

                    // Avatar pair
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const ProfileAvatar(initial: 'Y', size: 72, glow: true),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Icon(
                          Icons.favorite_rounded,
                          color: AppColors.secondary, size: 34,
                        ),
                      ),
                      ProfileAvatar(
                          initial: widget.profileInitial, size: 72, glow: true),
                    ]),
                    const SizedBox(height: 36),

                    GradientButton(
                      label: 'Send a message',
                      onPressed: widget.onChat,
                      icon: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 18),
                    ),
                    const SizedBox(height: 12),
                    GhostButton(
                        label: 'Keep exploring',
                        onPressed: widget.onDismiss),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  List<Widget> _buildSparkles(Size size) {
    final rng = math.Random(99);
    return List.generate(16, (i) {
      final angle = (i / 16) * math.pi * 2;
      final radius = 90.0 + rng.nextDouble() * 100;
      final x = size.width / 2 + math.cos(angle) * radius;
      final y = size.height / 2 - 60 + math.sin(angle) * radius;
      final sz = 3.0 + rng.nextDouble() * 8;
      final delay = rng.nextDouble();
      final isViolet = rng.nextBool();
      return Positioned(
        left: x - sz / 2, top: y - sz / 2,
        child: AnimatedBuilder(
          animation: _bgCtrl,
          builder: (_, __) {
            final pulse = math.sin(
                (_bgCtrl.value * math.pi * 2) + delay * math.pi * 2);
            final opacity = (0.3 + 0.7 * ((pulse + 1) / 2)).clamp(0.0, 1.0);
            return Container(
              width: sz, height: sz,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: opacity * 0.85),
                boxShadow: [
                  BoxShadow(
                    color: (isViolet ? AppColors.primary : AppColors.secondary)
                        .withValues(alpha: opacity * 0.7),
                    blurRadius: sz * 2.5,
                  ),
                ],
              ),
            );
          },
        ),
      );
    });
  }
}

// ══════════════════════════════════════════════════════════
//  13. GENDER PILL
// ══════════════════════════════════════════════════════════
class GenderPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const GenderPill({
    super.key, required this.label,
    required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return MicroTapScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          gradient: selected ? brandGradient : null,
          color: selected ? null : AppColors.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? Colors.transparent : AppColors.border2,
            width: 1,
          ),
          boxShadow: selected
              ? neonGlow(AppColors.primary, intensity: 0.3)
              : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 13, fontWeight: FontWeight.w500,
            color: selected ? Colors.white : AppColors.t2,
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  14. MISC SHARED WIDGETS
// ══════════════════════════════════════════════════════════
class NeonDivider extends StatelessWidget {
  const NeonDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [
          Colors.transparent,
          Color(0x40A855F7),
          Color(0x40FF3D81),
          Colors.transparent,
        ]),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String value, label;

  const StatCard({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(children: [
        ShaderMask(
          shaderCallback: (b) => brandGradient.createShader(b),
          child: Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 11, color: AppColors.t3, fontWeight: FontWeight.w500),
        ),
      ]),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const SectionHeader(
      {super.key, required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Text(
        title,
        style: GoogleFonts.outfit(
          fontSize: 11, fontWeight: FontWeight.w700,
          color: AppColors.t3, letterSpacing: 1.4),
      ),
      const Spacer(),
      if (action != null)
        GestureDetector(
          onTap: onAction,
          child: Text(
            action!,
            style: GoogleFonts.dmSans(
              fontSize: 12, color: AppColors.primary,
              fontWeight: FontWeight.w600),
          ),
        ),
    ]);
  }
}
