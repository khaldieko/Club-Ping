// FILE: lib/screens/discover_screen.dart
// Discover Screen v5.6 — Performance fix + 30 profiles + Vibe System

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

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _ctrl     = CardSwiperController();
  final _profiles = List<Profile>.from(kMockProfiles);
  bool _empty     = false;
  bool _showMatch = false;
  String _matchName = '', _matchInitial = '';
  int _pingCount = 3;

  // Plain field — no setState needed; cardBuilder reads this every frame naturally
  bool _isDragging = false;

  final _bgKey = GlobalKey<AnimatedClubBackgroundState>();

  // No setState here — avoids double-rebuild during swipe.
  // cardBuilder is called every frame by CardSwiper, so _isDragging is read fresh each frame.
  void _onDragStart() {
    if (_isDragging) return;
    _isDragging = true;
    _bgKey.currentState?.setDragging(true);
  }

  void _onDragEnd() {
    if (!_isDragging) return;
    _isDragging = false;
    _bgKey.currentState?.setDragging(false);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  bool _onSwipe(int prev, int? next, CardSwiperDirection dir) {
    if (dir == CardSwiperDirection.right && prev < _profiles.length) {
      // Show match every 4th right-swipe to avoid blocking the first interaction
      if (_pingCount > 0 && prev % 4 == 3) {
        final name    = _profiles[prev].name;
        final initial = _profiles[prev].initial;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() {
            _showMatch    = true;
            _matchName    = name;
            _matchInitial = initial;
            _pingCount    = (_pingCount - 1).clamp(0, 99);
          });
        });
      }
    }
    if (next == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _empty = true);
      });
    }
    return true;
  }

  void _onTapBackground(TapDownDetails d) {
    _bgKey.currentState?.addRipple(d.localPosition);
    HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    final navHeight = MediaQuery.of(context).padding.bottom;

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
                child: _empty ? _buildEmpty() : Listener(
                  onPointerDown:   (_) => _onDragStart(),
                  onPointerUp:     (_) => _onDragEnd(),
                  onPointerCancel: (_) => _onDragEnd(),
                  child: CardSwiper(
                    controller: _ctrl,
                    cardsCount: _profiles.length,
                    numberOfCardsDisplayed: 1,
                    backCardOffset: const Offset(0, 24),
                    scale: 0.95,
                    padding: EdgeInsets.zero,
                    allowedSwipeDirection:
                        const AllowedSwipeDirection.only(left: true, right: true),
                    onSwipe: _onSwipe,
                    cardBuilder: (ctx, idx, pctX, pctY) =>
                        RepaintBoundary(
                          child: CardEntranceAnimation(
                            index: 0,
                            child: HolographicProfileCard(
                              key: ValueKey(_profiles[idx].id),
                              profile: _profiles[idx],
                              percentX: pctX.toDouble(),
                              isNewHere: _profiles[idx].isNew))),
                  )))),
              if (!_empty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(children: [
                    Expanded(child: PrevButton(locked: true)),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: SkipButton(
                      onPressed: () => _ctrl.swipe(CardSwiperDirection.left))),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: PingButton(
                      onPressed: () => _ctrl.swipe(CardSwiperDirection.right))),
                  ])),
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

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
      child: Row(children: [
        const NeonLogoSmall(),
        const Spacer(),
        const VibeWidget(activeUsers: 312),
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
