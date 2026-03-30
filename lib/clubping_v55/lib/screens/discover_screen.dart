// FILE: lib/screens/discover_screen.dart
// Discover Screen v5.5 — "The Dancefloor"
//
// Upgrades from v5:
//   - PingButton.onBassHit triggers triggerPulse() on the background
//     → gentle whole-screen magenta ambient pulse after a successful ping
//   - GestureDetector tap → addRipple() at exact tap position
//   - screenSeed=0 (dancefloor: cool violet, fastest lasers)
//   - Subwoofer floor signature (871ms irrational period)
//   - isNewHere on indices 0, 3, 5 (organic, not every-other)
//   - HolographicProfileCard replaces old _HolographicCard

import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen>
    with SingleTickerProviderStateMixin {
  final _ctrl     = CardSwiperController();
  final _profiles = List<Profile>.from(kMockProfiles);
  bool _empty     = false;
  bool _showMatch = false;
  String _matchName = '', _matchInitial = '';
  int _pingCount = 3;

  final _bgKey = GlobalKey<AnimatedClubBackgroundState>();

  // Subwoofer floor pulse — 871ms irrational period
  late AnimationController _floorCtrl;
  late Animation<double> _floorPulse;

  @override
  void initState() {
    super.initState();
    _floorCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 871))
      ..repeat(reverse: true);
    _floorPulse = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _floorCtrl, curve: Curves.easeInOutSine));
  }

  @override
  void dispose() { _ctrl.dispose(); _floorCtrl.dispose(); super.dispose(); }

  bool _onSwipe(int prev, int? next, CardSwiperDirection dir) {
    if (dir == CardSwiperDirection.right && prev < _profiles.length) {
      if (_pingCount > 0 && prev % 2 == 0) {
        setState(() {
          _showMatch    = true;
          _matchName    = _profiles[prev].name;
          _matchInitial = _profiles[prev].initial;
          _pingCount    = (_pingCount - 1).clamp(0, 99);
        });
        // Ambient pulse on successful match
        _bgKey.currentState?.triggerPulse(AppColors.magenta);
      }
    }
    if (next == null) setState(() => _empty = true);
    return true;
  }

  void _onTapBackground(TapDownDetails d) {
    _bgKey.currentState?.addRipple(d.localPosition);
    HapticFeedback.lightImpact();
  }

  void _onPingHit() {
    // Broadcast ambient pulse immediately on Ping! button press
    _bgKey.currentState?.triggerPulse(AppColors.magenta);
  }

  @override
  Widget build(BuildContext context) {
    final navHeight = 68.0 + MediaQuery.of(context).padding.bottom + 8;

    return AnimatedClubBackground(
      key: _bgKey,
      showFullScene: false,
      screenSeed: 0,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: GestureDetector(
          onTapDown: _onTapBackground,
          behavior: HitTestBehavior.translucent,
          child: Stack(children: [
            SafeArea(bottom: false, child: Column(children: [
              _buildTopBar(),
              Expanded(child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: _empty ? _buildEmpty() : CardSwiper(
                  controller: _ctrl,
                  cardsCount: _profiles.length,
                  numberOfCardsDisplayed: _profiles.length >= 3 ? 3 : _profiles.length,
                  backCardOffset: const Offset(0, 28),
                  scale: 0.93,
                  padding: EdgeInsets.zero,
                  allowedSwipeDirection:
                      const AllowedSwipeDirection.only(left: true, right: true),
                  onSwipe: _onSwipe,
                  cardBuilder: (ctx, idx, pctX, pctY) =>
                      CardEntranceAnimation(index: idx,
                        child: HolographicProfileCard(
                          profile: _profiles[idx],
                          percentX: pctX,
                          isNewHere: idx == 0 || idx == 3 || idx == 5)),
                ))),
              if (!_empty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(children: [
                    const Expanded(child: PrevButton(locked: true)),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: SkipButton(
                      onPressed: () => _ctrl.swipe(CardSwiperDirection.left))),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: PingButton(
                      onPressed: () => _ctrl.swipe(CardSwiperDirection.right),
                      onBassHit: _onPingHit)),
                  ])),
              // Signature dancefloor detail: subwoofer floor pulse
              _buildFloorSignature(),
              SizedBox(height: navHeight),
            ])),
            if (_showMatch)
              MatchCelebrationOverlay(
                profileName: _matchName,
                profileInitial: _matchInitial,
                onChat:    () => setState(() => _showMatch = false),
                onDismiss: () => setState(() => _showMatch = false)),
          ]),
        ),
      ),
    );
  }

  Widget _buildFloorSignature() {
    return AnimatedBuilder(
      animation: _floorPulse,
      builder: (_, __) => SizedBox(
        height: 6,
        child: CustomPaint(
          painter: _FloorSubwooferPainter(_floorPulse.value),
          size: Size(MediaQuery.of(context).size.width, 6))));
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
      child: Row(children: [
        const NeonLogoSmall(),
        const Spacer(),
        const HeatBadge(value: 312),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.green.withOpacity(0.1),
            border: Border.all(color: AppColors.green.withOpacity(0.4), width: 1),
            borderRadius: BorderRadius.circular(18)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 6, height: 6, margin: const EdgeInsets.only(right: 5),
              decoration: BoxDecoration(
                color: AppColors.green, shape: BoxShape.circle,
                boxShadow: neonGlow(AppColors.green, intensity: 0.7))),
            Text('312', style: GoogleFonts.spaceGrotesk(
              fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.green)),
          ])),
        const SizedBox(width: 8),
        PingCountBadge(count: _pingCount),
      ]));
  }

  Widget _buildEmpty() {
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 100, height: 100,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.cyan.withOpacity(0.3), width: 1.5),
          color: AppColors.cyan.withOpacity(0.05)),
        child: const Icon(Icons.people_outline_rounded, size: 48, color: AppColors.t3)),
      const SizedBox(height: 20),
      Text("You've scanned everyone!", style: GoogleFonts.spaceGrotesk(
        fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.t1,
        letterSpacing: jitteredTracking(11, -0.2))),
      const SizedBox(height: 8),
      Text('New people arrive constantly.', style: GoogleFonts.spaceGrotesk(
        fontSize: 14, color: AppColors.t2)),
      const SizedBox(height: 28),
      GradientButton(label: 'Scan Again', height: 50,
        onPressed: () => setState(() => _empty = false)),
    ]));
  }
}

// ── Subwoofer floor pulse ─────────────────────────────────
class _FloorSubwooferPainter extends CustomPainter {
  final double pulse;
  _FloorSubwooferPainter(this.pulse);
  @override
  void paint(Canvas canvas, Size size) {
    final alpha = 0.06 + pulse * 0.09;
    canvas.drawRect(Offset.zero & size,
      Paint()
        ..shader = LinearGradient(colors: [
          AppColors.violet.withOpacity(alpha * 1.4),
          AppColors.magenta.withOpacity(alpha),
          AppColors.violet.withOpacity(alpha * 0.55),
          Colors.transparent,
        ], stops: const [0.0, 0.35, 0.7, 1.0]).createShader(Offset.zero & size)
        ..blendMode = BlendMode.screen);
    // Hot edge line — stops at 80% width (DJ is on the left)
    canvas.drawLine(const Offset(0, 1), Offset(size.width * 0.8, 1),
      Paint()
        ..color = AppColors.violet.withOpacity(alpha * 0.8)
        ..strokeWidth = 1.0
        ..blendMode = BlendMode.screen);
  }
  @override bool shouldRepaint(_FloorSubwooferPainter old) => old.pulse != pulse;
}
