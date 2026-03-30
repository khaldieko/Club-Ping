import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/cp_theme.dart';

class MatchAnimationScreen extends StatefulWidget {
  final Map<String, dynamic> person;
  final VoidCallback onOpenChannel;

  const MatchAnimationScreen({
    super.key,
    required this.person,
    required this.onOpenChannel,
  });

  @override
  State<MatchAnimationScreen> createState() => _MatchAnimationScreenState();
}

class _MatchAnimationScreenState extends State<MatchAnimationScreen>
    with TickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _avatarsIn; // 0.00–0.30
  late final Animation<double> _burst;     // 0.28–0.55
  late final Animation<double> _titleIn;   // 0.48–0.72
  late final Animation<double> _cardIn;    // 0.68–1.00

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..forward();

    _avatarsIn = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.00, 0.30, curve: Curves.easeOutCubic),
    );
    _burst = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.28, 0.55),
    );
    _titleIn = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.48, 0.72, curve: Curves.easeOut),
    );
    _cardIn = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.68, 1.00, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: CpColors.bg,
      body: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              // Background radial glow during burst
              if (_burst.value > 0)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          CpColors.neon.withValues(alpha: 0.18 * _burst.value),
                          Colors.transparent,
                        ],
                        radius: 0.85,
                      ),
                    ),
                  ),
                ),

              // Burst particles
              if (_burst.value > 0)
                CustomPaint(
                  size: Size(size.width, size.width),
                  painter: _BurstPainter(progress: _burst.value),
                ),

              // Left avatar (MY initial)
              Positioned(
                top: size.height * 0.28,
                left: Tween<double>(
                  begin: -size.width * 0.25,
                  end: size.width * 0.06,
                ).evaluate(_avatarsIn),
                child: _Avatar(
                  initial: 'ME',
                  borderColor: CpColors.neon2,
                  burstValue: _burst.value,
                ),
              ),

              // Right avatar (matched person)
              Positioned(
                top: size.height * 0.28,
                right: Tween<double>(
                  begin: -size.width * 0.25,
                  end: size.width * 0.06,
                ).evaluate(_avatarsIn),
                child: _Avatar(
                  initial: widget.person['initial'] ?? '?',
                  borderColor: CpColors.pink,
                  burstValue: _burst.value,
                ),
              ),

              // "IT'S A MATCH!" title
              if (_titleIn.value > 0)
                Positioned(
                  top: size.height * 0.47,
                  child: Opacity(
                    opacity: _titleIn.value,
                    child: Transform.translate(
                      offset: Offset(0, (1 - _titleIn.value) * -30),
                      child: Column(
                        children: [
                          const Text(
                            "IT'S A",
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 13,
                              letterSpacing: 6,
                              color: CpColors.muted,
                            ),
                          ),
                          Text(
                            'MATCH!',
                            style: GoogleFonts.orbitron(
                              fontSize: 52,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 4,
                              shadows: [
                                Shadow(
                                  color: CpColors.neon.withValues(alpha: 0.9),
                                  blurRadius: 30,
                                ),
                                const Shadow(
                                  color: CpColors.neon2,
                                  blurRadius: 60,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Squeeze-page card from bottom
              if (_cardIn.value > 0)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Opacity(
                    opacity: _cardIn.value,
                    child: Transform.translate(
                      offset: Offset(0, (1 - _cardIn.value) * 90),
                      child: _SqueezeCard(
                        person: widget.person,
                        onOpenChannel: widget.onOpenChannel,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ── Avatar bubble ────────────────────────────────────────────────────────────
class _Avatar extends StatelessWidget {
  final String initial;
  final Color borderColor;
  final double burstValue;

  const _Avatar({
    required this.initial,
    required this.borderColor,
    required this.burstValue,
  });

  @override
  Widget build(BuildContext context) {
    final squeeze = burstValue > 0
        ? (1.0 + sin(burstValue * pi * 3) * 0.12 * (1 - burstValue))
        : 1.0;

    return Transform.scale(
      scale: squeeze,
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: CpColors.bg2,
          border: Border.all(color: borderColor, width: 2),
          boxShadow: [
            BoxShadow(
              color: borderColor.withValues(alpha: 0.55),
              blurRadius: 24,
              spreadRadius: 4,
            ),
          ],
        ),
        child: Center(
          child: Text(
            initial.toUpperCase(),
            style: TextStyle(
              color: borderColor,
              fontSize: initial.length > 2 ? 16 : 28,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Squeeze-page card ────────────────────────────────────────────────────────
class _SqueezeCard extends StatelessWidget {
  final Map<String, dynamic> person;
  final VoidCallback onOpenChannel;

  const _SqueezeCard({
    required this.person,
    required this.onOpenChannel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 44),
      decoration: const BoxDecoration(
        color: CpColors.cardBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: CpColors.border, width: 1.5)),
      ),
      child: Column(
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: CpColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 22),

          Text(
            person['name'] ?? '',
            style: GoogleFonts.orbitron(
              fontSize: 30,
              color: Colors.white,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${person['loc']} · SAME VENUE NOW',
            style: const TextStyle(
              color: CpColors.cyan,
              fontSize: 11,
              letterSpacing: 2,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '"${person['bio']}"',
            style: const TextStyle(color: CpColors.muted, fontSize: 13, height: 1.5),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 28),

          // OPEN CHANNEL button
          GestureDetector(
            onTap: onOpenChannel,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 17),
              decoration: BoxDecoration(
                color: CpColors.neon,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: CpColors.neon.withValues(alpha: 0.5),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'OPEN CHANNEL  →',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Keep Scanning button
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: CpColors.border),
              ),
              child: const Center(
                child: Text(
                  'Keep Scanning',
                  style: TextStyle(color: CpColors.muted, fontSize: 14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Burst particle painter ───────────────────────────────────────────────────
class _BurstPainter extends CustomPainter {
  final double progress;

  static final List<_Particle> _particles = List.generate(28, (i) {
    final rng = Random(i * 13 + 7);
    final angle = (i / 28) * pi * 2;
    return _Particle(
      angle: angle,
      speed: 0.45 + rng.nextDouble() * 0.55,
      size: 3.0 + rng.nextDouble() * 5.0,
      isNeon: i % 2 == 0,
    );
  });

  const _BurstPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width * 0.42;
    final alpha = (1.0 - progress).clamp(0.0, 1.0);

    for (final p in _particles) {
      final r = p.speed * maxR * progress;
      canvas.drawCircle(
        Offset(center.dx + cos(p.angle) * r, center.dy + sin(p.angle) * r),
        p.size * (1 - progress * 0.4),
        Paint()
          ..color = (p.isNeon ? CpColors.neon2 : CpColors.pink)
              .withValues(alpha: alpha * 0.9)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, p.size * 0.8),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.progress != progress;
}

class _Particle {
  final double angle, speed, size;
  final bool isNeon;
  const _Particle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.isNeon,
  });
}
