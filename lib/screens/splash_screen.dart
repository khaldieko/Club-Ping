
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'signup_screen.dart';
import 'main_shell.dart';
import 'terms_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _uiCtrl;
  late Animation<double> _logoFade, _btnFade, _logoScale;
  late Animation<Offset> _logoSlide;
  Venue _selectedVenue = kMockVenues.first;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ));
    _uiCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..forward();
    _logoFade = CurvedAnimation(
        parent: _uiCtrl,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOut));
    _logoScale = Tween<double>(begin: 0.88, end: 1.0).animate(
        CurvedAnimation(
            parent: _uiCtrl,
            curve: const Interval(0.0, 0.70, curve: Curves.easeOutBack)));
    _logoSlide = Tween<Offset>(begin: const Offset(0, 0.22), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _uiCtrl,
            curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic)));
    _btnFade = CurvedAnimation(
        parent: _uiCtrl,
        curve: const Interval(0.50, 1.0, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _uiCtrl.dispose();
    super.dispose();
  }

  void _showVenuePicker() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      isScrollControlled: true,
      builder: (_) => _VenuePickerSheet(
        venues: kMockVenues,
        selected: _selectedVenue,
        onSelect: (v) {
          HapticFeedback.lightImpact();
          setState(() => _selectedVenue = v);
          Navigator.pop(context);
        },
      ),
    );
  }

  void _goSignup() {
    HapticFeedback.mediumImpact();
    Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, a, __) => const SignupScreen(),
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: a, child: child),
          transitionDuration: const Duration(milliseconds: 400),
        ));
  }

  void _goLogin() => Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, __) => const MainShell(),
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ));

  @override
  Widget build(BuildContext context) {
    final mq         = MediaQuery.of(context);
    final safeTop    = mq.padding.top;
    final safeBottom = mq.padding.bottom;
    final screenH    = mq.size.height;

    return Scaffold(
      backgroundColor: const Color(0xFF1A0B32),
      body: AnimatedClubBackground(
        showFullScene: true,
        child: SizedBox.expand(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ── Top safe-area breathing room ─────────────────
              SizedBox(height: safeTop),

              // ── Logo + venue pill ─────────────────────────────
              Expanded(
                flex: 62,
                child: Align(
                  alignment: const Alignment(0, 0.79),
                  child: SlideTransition(
                    position: _logoSlide,
                    child: FadeTransition(
                      opacity: _logoFade,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Semantics(
                              label: 'ClubPing',
                              child: const _ScriptNeonLogo(),
                            ),
                            const SizedBox(height: 0),
                            Transform.translate(
                              offset: const Offset(0, -40),
                              child: Semantics(
                              label:
                                  '${_selectedVenue.name}, ${_selectedVenue.liveCount} people live. Tap to change venue.',
                              excludeSemantics: true,
                              child: _LightningVenuePill(
                                venue: _selectedVenue,
                                onTap: _showVenuePicker,
                              ),
                            ),
                            ),
                          ],
                        ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // ── CTA buttons pinned to the bottom 38 % ─────────
              Expanded(
                flex: 38,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: FadeTransition(
                    opacity: _btnFade,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                          28, 0, 28, safeBottom + 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          GradientButton(
                            label: 'Enter the Club',
                            height: 56,
                            onPressed: _goSignup,
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF0088), Color(0xFF8B00FF)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            glowColor: AppColors.magenta,
                          ),
                          const SizedBox(height: 16),
                          GhostButton(
                            label: 'Already a member? Log in',
                            onPressed: _goLogin,
                          ),
                          const SizedBox(height: 22),
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              PageRouteBuilder(
                                pageBuilder: (_, a, __) => const TermsScreen(),
                                transitionsBuilder: (_, a, __, child) =>
                                    FadeTransition(opacity: a, child: child),
                                transitionDuration:
                                    const Duration(milliseconds: 300),
                              ),
                            ),
                            // Minimum 44px touch target around the small text
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: RichText(
                                textAlign: TextAlign.center,
                                text: TextSpan(
                                  style: GoogleFonts.spaceGrotesk(
                                    fontSize: 11.5,
                                    color: Colors.white.withValues(alpha: 0.42),
                                  ),
                                  children: [
                                    const TextSpan(
                                        text: 'By continuing you agree to our '),
                                    TextSpan(
                                      text: 'Terms & Privacy',
                                      style: GoogleFonts.spaceGrotesk(
                                        fontSize: 11.5,
                                        color: AppColors.cyan
                                            .withValues(alpha: 0.80),
                                        decoration: TextDecoration.underline,
                                        decorationColor: AppColors.cyan
                                            .withValues(alpha: 0.55),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  NEON SIGN LOGO  (Great Vibes — flowing script)
//  "Club" = purple/magenta tube · "Ping" = cyan/blue tube
//  Stack trick: blurry glow layer behind solid white text
//  gives the real neon-tube depth seen in the reference image.
// ═══════════════════════════════════════════════════════════
class _ScriptNeonLogo extends StatelessWidget {
  const _ScriptNeonLogo();

  @override
  Widget build(BuildContext context) {
    // Logo floats upward into empty space — allocates only 20 px in the Column
    // so the text position is unaffected, while visually the logo is 3× bigger.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Transform.translate(
          offset: const Offset(40, 0),
          child: SizedBox(
          width: 320,
          height: 20,
          child: OverflowBox(
            maxWidth: 200,
            maxHeight: 200,
            alignment: Alignment.bottomCenter,
            child: Image.asset(
              'assets/images/logo.png',
              width: 200,
              height: 200,
              fit: BoxFit.contain,
            ),
          ),
        ),
        ),
        const SizedBox(height: 0),
        Transform.translate(
          offset: const Offset(0, -25),
          child: RichText(
          textWidthBasis: TextWidthBasis.longestLine,
          textAlign: TextAlign.center,
          text: TextSpan(children: [
            TextSpan(
              text: 'Club',
              style: GoogleFonts.badScript(
                fontSize: 85,
                color: Colors.white,
                shadows: const [
                  Shadow(color: Color(0xFF7700CC), blurRadius: 140),
                  Shadow(color: Color(0xFF9900EE), blurRadius: 100),
                  Shadow(color: Color(0xFFAA00FF), blurRadius: 70),
                  Shadow(color: Color(0xFFBB44FF), blurRadius: 40),
                  Shadow(color: Color(0xFFCC77FF), blurRadius: 18),
                  Shadow(color: Color(0xFFEEBBFF), blurRadius: 7),
                  Shadow(color: Color(0xFFDDAAFF), blurRadius: 4),
                  Shadow(color: Colors.white,      blurRadius: 1),
                ],
              ),
            ),
            TextSpan(
              text: 'Ping',
              style: GoogleFonts.badScript(
                fontSize: 85,
                color: Colors.white,
                shadows: const [
                  Shadow(color: Color(0xFF003EAA), blurRadius: 140),
                  Shadow(color: Color(0xFF0066DD), blurRadius: 100),
                  Shadow(color: Color(0xFF0099FF), blurRadius: 70),
                  Shadow(color: Color(0xFF33BBFF), blurRadius: 40),
                  Shadow(color: Color(0xFF77DDFF), blurRadius: 18),
                  Shadow(color: Color(0xFFBBEEFF), blurRadius: 7),
                  Shadow(color: Color(0xFFAAEEFF), blurRadius: 4),
                  Shadow(color: Colors.white,      blurRadius: 1),
                ],
              ),
            ),
          ]),
        ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  LIGHTNING VENUE PILL  —  tappable, shows selected venue
// ═══════════════════════════════════════════════════════════
class _LightningVenuePill extends StatefulWidget {
  final Venue venue;
  final VoidCallback onTap;
  const _LightningVenuePill({required this.venue, required this.onTap});
  @override
  State<_LightningVenuePill> createState() => _LightningVenuePillState();
}

class _LightningVenuePillState extends State<_LightningVenuePill>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  // Wall-clock start time — gives a continuously increasing elapsed seconds
  // value that never resets, so the neon strip loops with no visible jump.
  late final DateTime _startTime;

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();
    // Duration only drives frame callbacks; the painter uses elapsed wall time.
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 10))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) {
          final t = DateTime.now().difference(_startTime).inMilliseconds / 1000.0;
          return CustomPaint(
            painter: _LightningBorderPainter(t),
            child: child,
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.28),
                  width: 1.3,
                ),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                // Live pulse dot — signals real-time activity
                _LiveDot(),
                const SizedBox(width: 8),
                Text(
                  widget.venue.name,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(width: 10),
                Icon(Icons.people_rounded,
                    color: Colors.white.withValues(alpha: 0.85), size: 17),
                const SizedBox(width: 4),
                Text(
                  '${widget.venue.liveCount}',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.keyboard_arrow_down_rounded,
                    color: Colors.white.withValues(alpha: 0.60), size: 20),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  LIVE PULSE DOT
//  Pulsing green dot shown in the venue pill.
// ═══════════════════════════════════════════════════════════
class _LiveDot extends StatefulWidget {
  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, __) => Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.green,
          boxShadow: [
            BoxShadow(
              color: AppColors.green.withValues(alpha: 0.4 + _pulse.value * 0.45),
              blurRadius: 4 + _pulse.value * 6,
              spreadRadius: _pulse.value * 2,
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  VENUE PICKER BOTTOM SHEET
// ═══════════════════════════════════════════════════════════
class _VenuePickerSheet extends StatelessWidget {
  final List<Venue> venues;
  final Venue selected;
  final void Function(Venue) onSelect;
  const _VenuePickerSheet({
    required this.venues,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF180030).withValues(alpha: 0.92),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.12), width: 1),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
              20, 12, 20, MediaQuery.of(context).padding.bottom + 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Handle bar
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Header
            Row(children: [
              Text(
                'SELECT VENUE',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 3.0,
                  color: AppColors.cyan.withValues(alpha: 0.80),
                ),
              ),
            ]),
            const SizedBox(height: 14),

            // Venue list
            ...venues.map((v) => _VenueRow(
                  venue: v,
                  isSelected: v.id == selected.id,
                  onTap: () => onSelect(v),
                )),
          ]),
        ),
      ),
    );
  }
}

class _VenueRow extends StatelessWidget {
  final Venue venue;
  final bool isSelected;
  final VoidCallback onTap;
  const _VenueRow(
      {required this.venue, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.cyan.withValues(alpha: 0.10)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.cyan.withValues(alpha: 0.45)
                : Colors.white.withValues(alpha: 0.08),
            width: isSelected ? 1.3 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                      color: AppColors.cyan.withValues(alpha: 0.12),
                      blurRadius: 14)
                ]
              : null,
        ),
        child: Row(children: [
          // Live dot
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? AppColors.cyan : AppColors.green,
              boxShadow: [
                BoxShadow(
                    color: (isSelected ? AppColors.cyan : AppColors.green)
                        .withValues(alpha: 0.7),
                    blurRadius: 6)
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Name + neighborhood
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                venue.name,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.80),
                ),
              ),
              Text(
                venue.neighborhood,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.38),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ]),
          ),
          // Live count
          Row(children: [
            Icon(Icons.people_rounded,
                color: Colors.white.withValues(alpha: 0.50), size: 15),
            const SizedBox(width: 4),
            Text(
              '${venue.liveCount}',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isSelected
                    ? AppColors.cyan
                    : Colors.white.withValues(alpha: 0.60),
              ),
            ),
          ]),
          if (isSelected) ...[
            const SizedBox(width: 10),
            const Icon(Icons.check_circle_rounded, color: AppColors.cyan, size: 18),
          ],
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  NEON STRIP BORDER PAINTER
//  A thick glowing neon strip that travels continuously
//  around the pill border, colour-shifting between
//  bright pink, bright blue and purple. Seamless loop.
// ═══════════════════════════════════════════════════════════
class _LightningBorderPainter extends CustomPainter {
  final double t;
  _LightningBorderPainter(this.t);

  static const _pink   = Color(0xFFFF0099);
  static const _blue   = Color(0xFF00BBFF);
  static const _purple = Color(0xFFAA00FF);

  /// Pink → Blue → Purple → Pink cycle based on [frac] ∈ [0, 1).
  Color _neonColor(double frac) {
    final f = frac % 1.0;
    if (f < 1 / 3) {
      return Color.lerp(_pink, _blue, f * 3)!;
    } else if (f < 2 / 3) {
      return Color.lerp(_blue, _purple, (f - 1 / 3) * 3)!;
    } else {
      return Color.lerp(_purple, _pink, (f - 2 / 3) * 3)!;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final r = h / 2;
    final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, h), Radius.circular(r));

    // Strip head travels at 0.38 loops/sec  →  ~2.6 s per full lap.
    // Color cycles at 0.22 loops/sec         →  ~4.5 s per cycle.
    // Different periods → repeat pattern takes ~11 s to recur.
    final headFrac  = (t * 0.38) % 1.0;
    final colorFrac = (t * 0.22) % 1.0;
    final color     = _neonColor(colorFrac);

    // ── 1. Faint full-pill ambient glow ───────────────────
    // Gives the pill a permanent neon halo so the strip reads
    // as a bright highlight travelling over a lit border.
    canvas.drawRRect(rrect, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..color = color.withValues(alpha: 0.14)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));

    // ── 2. Dim base rim ───────────────────────────────────
    canvas.drawRRect(rrect, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = color.withValues(alpha: 0.22));

    // ── 3. Traveling neon strip ───────────────────────────
    const n       = 120;             // perimeter sample count
    const stripPc = 0.38;            // strip covers 38 % of perimeter
    final pts      = _buildPerimeter(w, h, n);
    final stripLen = (n * stripPc).toInt();
    final headIdx  = (headFrac * n).toInt();

    // Build the strip path, wrapping around the perimeter seamlessly.
    final strip = Path();
    for (int i = 0; i <= stripLen; i++) {
      final idx = (headIdx - stripLen + i + n * 4) % n;
      final pt  = pts[idx];
      if (i == 0) {
        strip.moveTo(pt.dx, pt.dy);
      } else {
        strip.lineTo(pt.dx, pt.dy);
      }
    }

    // Pass 1 — wide outer bloom
    canvas.drawPath(strip, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20));

    // Pass 2 — medium glow body
    canvas.drawPath(strip, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: 0.65)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));

    // Pass 3 — bright neon tube
    canvas.drawPath(strip, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: 0.95));

    // Pass 4 — hot white specular core
    canvas.drawPath(strip, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: 0.82));
  }

  /// Generates [n] evenly-spaced points around the pill perimeter.
  List<Offset> _buildPerimeter(double w, double h, int n) {
    final r        = h / 2;
    final straight = math.max(0.0, w - 2 * r);
    final arcLen   = math.pi * r;
    final total    = 2 * straight + 2 * arcLen;
    final points   = <Offset>[];

    for (int i = 0; i < n; i++) {
      final s = (i / n) * total;
      late Offset pt;

      if (s < straight) {
        pt = Offset(r + s, 0);
      } else if (s < straight + arcLen) {
        final a = -math.pi / 2 + (s - straight) / r;
        pt = Offset((w - r) + r * math.cos(a), r + r * math.sin(a));
      } else if (s < 2 * straight + arcLen) {
        final ss = s - straight - arcLen;
        pt = Offset((w - r) - ss, h);
      } else {
        final a = math.pi / 2 + (s - 2 * straight - arcLen) / r;
        pt = Offset(r + r * math.cos(a), r + r * math.sin(a));
      }

      points.add(pt);
    }
    return points;
  }

  @override
  bool shouldRepaint(_LightningBorderPainter old) => old.t != t;
}
