import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import '../models/models.dart';
import 'ping_store_screen.dart';
import 'settings_screen.dart';
import 'splash_screen.dart';

// ─────────────────────────────────────────────────────────────
//  HOME SCREEN — entry point after auth
//  Flow: Mode Selection → Geofence Gate → Main Shell
// ─────────────────────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _mode;

  @override
  Widget build(BuildContext context) {
    if (_mode == null) {
      return _ModeSelectionView(
          onSelect: (m) => setState(() => _mode = m));
    }
    return _MainShell(
      mode: _mode!,
      onChangeMode: () => setState(() => _mode = null),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  MODE SELECTION VIEW
// ─────────────────────────────────────────────────────────────

class _ModeSelectionView extends StatelessWidget {
  final ValueChanged<String> onSelect;
  const _ModeSelectionView({required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 48),
              // Logo
              const NeonLogo(fontSize: 42, dark: false),
              const SizedBox(height: 8),
              Text(
                'CHOOSE YOUR VIBE TONIGHT',
                style: GoogleFonts.dmSans(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  letterSpacing: 3,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              // VIBES mode
              _ModeCard(
                title: 'Vibes',
                subtitle: 'Meet people · Chat · Chill dance',
                icon: Icons.explore_rounded,
                gradient: brandGradient,
                onTap: () => onSelect('vibes'),
              ),
              const SizedBox(height: 16),
              // HEAT mode
              _ModeCard(
                title: 'Heat',
                subtitle: 'Dance · Link up · Get the night started',
                icon: Icons.local_fire_department_rounded,
                gradient: const LinearGradient(
                  colors: [Color(0xFFE040CC), Color(0xFFFF6B6B)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                onTap: () => onSelect('heat'),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final LinearGradient gradient;
  final VoidCallback onTap;

  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 28),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: glowShadow(AppColors.primary, intensity: 0.5),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 40),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.dmSans(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.dmSans(
                      color: Colors.white.withValues(alpha: 0.3),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.white70, size: 18),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  GEOFENCE GATE
// ─────────────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────────────
//  MAIN SHELL — 3-tab nav
// ─────────────────────────────────────────────────────────────

class _MainShell extends StatefulWidget {
  final String mode;
  final VoidCallback onChangeMode;
  const _MainShell({required this.mode, required this.onChangeMode});

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int _tab = 0;

  // Ping system
  int _pingsRemaining = 3;
  int _pingsSent = 0;
  DateTime _lastRefill = DateTime.now();
  Timer? _refillTimer;

  // Matches & messages
  final List<Match> _matches = List.from(kMockMatches);

  @override
  void initState() {
    super.initState();
    _refillTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted) return;
      final elapsed = DateTime.now().difference(_lastRefill);
      if (elapsed.inHours >= 6 && _pingsRemaining < 3) {
        setState(() {
          _pingsRemaining = 3;
          _lastRefill = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _refillTimer?.cancel();
    super.dispose();
  }

  void _onMatchAdded(Profile p) {
    setState(() {
      final exists = _matches.any((m) => m.profile.id == p.id);
      if (!exists) {
        _matches.insert(0, Match(
          id: 'm_${p.id}_${DateTime.now().millisecondsSinceEpoch}',
          profile: p,
          messages: [],
          matchedAt: DateTime.now(),
        ));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _tab,
        children: [
          _DiscoverTab(
            mode: widget.mode,
            onChangeMode: widget.onChangeMode,
            pingsRemaining: _pingsRemaining,
            pingsSent: _pingsSent,
            onPingUsed: () => setState(() {
              if (_pingsRemaining > 0) {
                _pingsRemaining--;
                _pingsSent++;
              }
            }),
            onNoPings: _showNoPingsSheet,
            onMatchAdded: _onMatchAdded,
            onOpenStore: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    PingStoreScreen(currentPings: _pingsRemaining),
              ),
            ),
          ),
          _PingTab(matches: _matches),
          _ProfileTab(
            pingsSent: _pingsSent,
            matchCount: _matches.length,
          ),
        ],
      ),
      bottomNavigationBar: _ClubPingNavBar(
        currentIndex: _tab,
        unreadPings: _matches.fold(0, (sum, m) => sum + m.unreadCount),
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }

  void _showNoPingsSheet() {
    final elapsed = DateTime.now().difference(_lastRefill);
    final remaining =
        (const Duration(hours: 6) - elapsed).inMinutes.clamp(0, 360);
    final h = remaining ~/ 60;
    final m = remaining % 60;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: brandGradient,
                shape: BoxShape.circle,
                boxShadow: glowShadow(AppColors.primary),
              ),
              child: const Icon(Icons.bolt_rounded,
                  color: Colors.white, size: 36),
            ),
            const SizedBox(height: 16),
            Text(
              'Out of pings',
              style: GoogleFonts.dmSans(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Free refill in ${h}h ${m}m',
              style: GoogleFonts.dmSans(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            GradientButton(
              label: 'Buy more pings',
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        PingStoreScreen(currentPings: _pingsRemaining),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  CUSTOM NAV BAR
// ─────────────────────────────────────────────────────────────

class _ClubPingNavBar extends StatelessWidget {
  final int currentIndex;
  final int unreadPings;
  final ValueChanged<int> onTap;

  const _ClubPingNavBar({
    required this.currentIndex,
    required this.unreadPings,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              _NavItem(
                icon: Icons.explore_outlined,
                iconActive: Icons.explore_rounded,
                label: 'Discover',
                active: currentIndex == 0,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: Icons.bolt_outlined,
                iconActive: Icons.bolt_rounded,
                label: 'Pings',
                active: currentIndex == 1,
                onTap: () => onTap(1),
                badge: unreadPings,
              ),
              _NavItem(
                icon: Icons.person_outline_rounded,
                iconActive: Icons.person_rounded,
                label: 'Profile',
                active: currentIndex == 2,
                onTap: () => onTap(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData iconActive;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final int? badge;

  const _NavItem({
    required this.icon,
    required this.iconActive,
    required this.label,
    required this.active,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.primary.withValues(alpha: 0.3)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      active ? iconActive : icon,
                      size: 24,
                      color: active
                          ? AppColors.primary
                          : AppColors.navUnselected,
                    ),
                  ),
                  if (badge != null && badge! > 0)
                    Positioned(
                      right: 2,
                      top: 2,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          gradient: brandGradient,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$badge',
                          style: GoogleFonts.dmSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  fontWeight:
                      active ? FontWeight.w700 : FontWeight.w400,
                  color: active
                      ? AppColors.primary
                      : AppColors.navUnselected,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  DISCOVER TAB
// ─────────────────────────────────────────────────────────────

class _DiscoverTab extends StatefulWidget {
  final String mode;
  final VoidCallback onChangeMode;
  final int pingsRemaining;
  final int pingsSent;
  final VoidCallback onPingUsed;
  final VoidCallback onNoPings;
  final ValueChanged<Profile> onMatchAdded;
  final VoidCallback onOpenStore;

  const _DiscoverTab({
    required this.mode,
    required this.onChangeMode,
    required this.pingsRemaining,
    required this.pingsSent,
    required this.onPingUsed,
    required this.onNoPings,
    required this.onMatchAdded,
    required this.onOpenStore,
  });

  @override
  State<_DiscoverTab> createState() => _DiscoverTabState();
}

class _DiscoverTabState extends State<_DiscoverTab> {
  final _controller = CardSwiperController();
  final List<Profile> _profiles = List.from(kMockProfiles);
  int _currentIndex = 0;
  bool _deckEmpty = false;
  final _rng = Random();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _onSwipe(int prev, int? next, CardSwiperDirection dir) {
    if (dir == CardSwiperDirection.right ||
        dir == CardSwiperDirection.top) {
      if (prev < _profiles.length) {
        widget.onPingUsed();
        final p = _profiles[prev];
        if (_rng.nextDouble() > 0.4) {
          WidgetsBinding.instance.addPostFrameCallback(
              (_) => _showMatchSnack(p));
          widget.onMatchAdded(p);
        }
      }
    }
    if (next == null) {
      setState(() => _deckEmpty = true);
    } else {
      setState(() => _currentIndex = next);
    }
    return true;
  }

  void _showMatchSnack(Profile p) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        duration: const Duration(seconds: 3),
        content: _MatchToast(profile: p)
            .animate()
            .slideY(
                begin: 0.4,
                curve: Curves.easeOutCubic,
                duration: 400.ms)
            .fadeIn(duration: 300.ms),
      ),
    );
  }

  void _manualSwipe(CardSwiperDirection dir) {
    if (_deckEmpty || _currentIndex >= _profiles.length) return;
    if (dir == CardSwiperDirection.right ||
        dir == CardSwiperDirection.top) {
      if (widget.pingsRemaining <= 0) {
        widget.onNoPings();
        return;
      }
    }
    _controller.swipe(dir);
  }

  @override
  Widget build(BuildContext context) {
    final modeColor = widget.mode == 'heat'
        ? AppColors.secondary
        : AppColors.primary;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: [
                  const NeonLogo(fontSize: 26, dark: false),
                  const Spacer(),
                  // Mode badge — tap to change mode
                  GestureDetector(
                    onTap: widget.onChangeMode,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: modeColor.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: modeColor.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.mode.toUpperCase(),
                            style: GoogleFonts.dmSans(
                              color: modeColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.swap_horiz_rounded,
                              size: 12, color: modeColor),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Online count
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: AppColors.like,
                            shape: BoxShape.circle,
                            boxShadow:
                                glowShadow(AppColors.like, intensity: 0.8),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '312',
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Ping balance
                  GestureDetector(
                    onTap: widget.onOpenStore,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: brandGradient,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow:
                            glowShadow(AppColors.primary, intensity: 0.5),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.bolt_rounded,
                              color: Colors.white, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            '${widget.pingsRemaining}',
                            style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // ── Card stack
            Expanded(
              child: _deckEmpty
                  ? _EmptyDeck(onReset: () => setState(() {
                        _deckEmpty = false;
                        _currentIndex = 0;
                      }))
                  : Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 16),
                      child: CardSwiper(
                        controller: _controller,
                        cardsCount: _profiles.length,
                        numberOfCardsDisplayed:
                            _profiles.length >= 3
                                ? 3
                                : _profiles.length,
                        backCardOffset: const Offset(0, 28),
                        scale: 0.92,
                        padding: EdgeInsets.zero,
                        allowedSwipeDirection:
                            AllowedSwipeDirection.only(
                                left: true, right: true),
                        onSwipe: _onSwipe,
                        cardBuilder: (ctx, idx, pctX, pctY) =>
                            _ProfileCard(
                          profile: _profiles[idx],
                          percentX: pctX.toDouble(),
                        ),
                      ),
                    ),
            ),

            // ── Action buttons
            if (!_deckEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 4, 32, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ActionButton(
                      onTap: () => _manualSwipe(
                          CardSwiperDirection.left),
                      icon: Icons.close_rounded,
                      color: AppColors.nope,
                      size: 56,
                    ).animate().fadeIn(duration: 400.ms, delay: 100.ms)
                        .scale(begin: const Offset(0.7, 0.7), curve: Curves.easeOutBack),
                    _ActionButton(
                      onTap: () => _manualSwipe(
                          CardSwiperDirection.top),
                      icon: Icons.star_rounded,
                      color: AppColors.accent,
                      size: 46,
                    ).animate().fadeIn(duration: 400.ms, delay: 200.ms)
                        .scale(begin: const Offset(0.7, 0.7), curve: Curves.easeOutBack),
                    _ActionButton(
                      onTap: () => _manualSwipe(
                          CardSwiperDirection.right),
                      icon: Icons.favorite_rounded,
                      color: AppColors.like,
                      size: 56,
                    ).animate().fadeIn(duration: 400.ms, delay: 300.ms)
                        .scale(begin: const Offset(0.7, 0.7), curve: Curves.easeOutBack),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Profile card ──────────────────────────────────────────
class _ProfileCard extends StatelessWidget {
  final Profile profile;
  final double percentX;

  const _ProfileCard({required this.profile, required this.percentX});

  @override
  Widget build(BuildContext context) {
    final likeOpacity = (percentX / 100).clamp(0.0, 1.0);
    final nopeOpacity = (-percentX / 100).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Photo background
            _ProfilePhoto(url: profile.photoUrl),

            // Gradient overlay — top fade for badge readability only
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x55000000),
                    Colors.transparent,
                    Colors.transparent,
                  ],
                  stops: [0, 0.25, 1.0],
                ),
              ),
            ),

            // NEW badge
            if (profile.isNew)
              Positioned(
                top: 16,
                left: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: brandGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow:
                        glowShadow(AppColors.primary, intensity: 0.7),
                  ),
                  child: Text(
                    'NEW HERE',
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),

            // PING stamp
            if (likeOpacity > 0.01)
              Positioned(
                top: 44,
                left: 20,
                child: Opacity(
                  opacity: likeOpacity,
                  child: Transform.rotate(
                    angle: -0.18,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: AppColors.like, width: 3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'PING',
                        style: GoogleFonts.dmSans(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: AppColors.like,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // SKIP stamp
            if (nopeOpacity > 0.01)
              Positioned(
                top: 44,
                right: 20,
                child: Opacity(
                  opacity: nopeOpacity,
                  child: Transform.rotate(
                    angle: 0.18,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: AppColors.nope, width: 3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'SKIP',
                        style: GoogleFonts.dmSans(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: AppColors.nope,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Bottom info — glassmorphism frosted panel
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: GlassmorphismCard(
                borderRadius: 20,
                blurSigma: 14,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${profile.name}, ${profile.age}',
                            style: GoogleFonts.dmSans(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.1,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            profile.distance,
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.place_outlined,
                            color: Colors.white70, size: 13),
                        const SizedBox(width: 4),
                        Text(
                          profile.location,
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      profile.bio,
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.3),
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      children: profile.tags
                          .map((t) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.3),
                                  borderRadius:
                                      BorderRadius.circular(12),
                                  border: Border.all(
                                      color: Colors.white
                                          .withValues(alpha: 0.3)),
                                ),
                                child: Text(
                                  t,
                                  style: GoogleFonts.dmSans(
                                    fontSize: 11,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePhoto extends StatelessWidget {
  final String url;
  const _ProfilePhoto({required this.url});

  static const List<List<Color>> _gradients = [
    [Color(0xFF7B2FFF), Color(0xFFE040CC)],
    [Color(0xFF2D0A4E), Color(0xFF7B2FFF)],
    [Color(0xFFE040CC), Color(0xFFFF6B6B)],
    [Color(0xFF0A0018), Color(0xFF2D0A4E)],
    [Color(0xFF7B2FFF), Color(0xFF00D4FF)],
  ];

  @override
  Widget build(BuildContext context) {
    final idx = url.hashCode.abs() % _gradients.length;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _gradients[idx],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return Center(
            child: CircularProgressIndicator(
              value: progress.expectedTotalBytes != null
                  ? progress.cumulativeBytesLoaded /
                      progress.expectedTotalBytes!
                  : null,
              color: Colors.white54,
              strokeWidth: 2,
            ),
          );
        },
        errorBuilder: (_, __, ___) => Center(
          child: Text(
            url.isNotEmpty ? url[0].toUpperCase() : '?',
            style: GoogleFonts.dmSans(
              fontSize: 72,
              fontWeight: FontWeight.w800,
              color: Colors.white.withValues(alpha: 0.3),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final VoidCallback onTap;
  final IconData icon;
  final Color color;
  final double size;

  const _ActionButton({
    required this.onTap,
    required this.icon,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: color, size: size * 0.44),
      ),
    );
  }
}

class _EmptyDeck extends StatelessWidget {
  final VoidCallback onReset;
  const _EmptyDeck({required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(
                color: AppColors.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.people_outline_rounded,
                  size: 48, color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            Text(
              "You've seen everyone!",
              style: GoogleFonts.dmSans(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'New people arrive every few minutes. Check back soon.',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            GradientButton(label: 'See them again', onPressed: onReset),
          ],
        ),
      ),
    );
  }
}

class _MatchToast extends StatelessWidget {
  final Profile profile;
  const _MatchToast({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: brandGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: glowShadow(AppColors.primary),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              color: Colors.white.withValues(alpha: 0.3),
            ),
            child: ClipOval(
              child: Image.network(
                profile.photoUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(
                    profile.name[0],
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "It's a Ping! 🎉",
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${profile.name} is here — say hi!',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  PING TAB (matches + chat)
// ─────────────────────────────────────────────────────────────

class _PingTab extends StatefulWidget {
  final List<Match> matches;
  const _PingTab({required this.matches});

  @override
  State<_PingTab> createState() => _PingTabState();
}

class _PingTabState extends State<_PingTab> {
  Match? _openMatch;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          transitionBuilder: (child, anim) => SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
                parent: anim, curve: Curves.easeOutCubic)),
            child: child,
          ),
          child: _openMatch == null
              ? _MatchList(
                  key: const ValueKey('list'),
                  matches: widget.matches,
                  onOpen: (m) => setState(() => _openMatch = m),
                )
              : _ChatView(
                  key: ValueKey(_openMatch!.id),
                  match: _openMatch!,
                  onBack: () => setState(() => _openMatch = null),
                  onMessageSent: (text) {
                    setState(() {
                      _openMatch!.messages.add(Message(
                        id: DateTime.now().toString(),
                        senderId: 'me',
                        text: text,
                        timestamp: DateTime.now(),
                        isRead: true,
                      ));
                      Future.delayed(
                          const Duration(milliseconds: 1400), () {
                        if (mounted) {
                          setState(() {
                            final replies = [
                              'Ha, yes!! 🎉',
                              'Meet at the bar in 5?',
                              'The rooftop is amazing rn 🌙',
                              'This DJ is insane',
                              "I'm near the purple lights",
                            ];
                            final reply = replies[DateTime.now()
                                    .millisecond %
                                replies.length];
                            _openMatch!.messages.add(Message(
                              id: DateTime.now().toString(),
                              senderId: _openMatch!.profile.id,
                              text: reply,
                              timestamp: DateTime.now(),
                              isRead: false,
                            ));
                          });
                        }
                      });
                    });
                  },
                ),
        ),
      ),
    );
  }
}

class _MatchList extends StatelessWidget {
  final List<Match> matches;
  final ValueChanged<Match> onOpen;

  const _MatchList(
      {super.key, required this.matches, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pings',
                  style: GoogleFonts.dmSans(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${matches.length} mutual matches tonight',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (matches.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                  child: Text(
                    'NEW MATCHES',
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                SizedBox(
                  height: 100,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: matches.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(width: 16),
                    itemBuilder: (_, i) => _NewMatchBubble(
                      match: matches[i],
                      onTap: () => onOpen(matches[i]),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Divider(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Text(
                'MESSAGES',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, i) => _ThreadRow(
                match: matches[i],
                onTap: () => onOpen(matches[i]),
              ),
              childCount: matches.length,
            ),
          ),
        ] else ...[
          SliverFillRemaining(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceVariant,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.bolt_outlined,
                          size: 40, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No pings yet',
                      style: GoogleFonts.dmSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Start swiping to connect with people here tonight.',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class _NewMatchBubble extends StatelessWidget {
  final Match match;
  final VoidCallback onTap;

  const _NewMatchBubble({required this.match, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: brandGradient,
                  boxShadow: glowShadow(AppColors.primary, intensity: 0.5),
                ),
                padding: const EdgeInsets.all(2.5),
                child: ClipOval(
                  child: Image.network(
                    match.profile.photoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.surfaceVariant,
                      alignment: Alignment.center,
                      child: Text(
                        match.profile.name[0],
                        style: GoogleFonts.dmSans(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 2,
                bottom: 2,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppColors.like,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppColors.background, width: 2.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            match.profile.name,
            style: GoogleFonts.dmSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThreadRow extends StatelessWidget {
  final Match match;
  final VoidCallback onTap;

  const _ThreadRow({required this.match, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final last = match.lastMessage;
    final hasUnread = match.unreadCount > 0;

    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: softShadow,
          ),
          child: Row(
            children: [
              Stack(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: hasUnread ? brandGradient : null,
                      color: hasUnread
                          ? null
                          : AppColors.surfaceVariant,
                    ),
                    padding: const EdgeInsets.all(2),
                    child: ClipOval(
                      child: Image.network(
                        match.profile.photoUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: AppColors.surfaceVariant,
                          alignment: Alignment.center,
                          child: Text(
                            match.profile.name[0],
                            style: GoogleFonts.dmSans(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (hasUnread)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          gradient: brandGradient,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: AppColors.background,
                              width: 2),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${match.unreadCount}',
                          style: GoogleFonts.dmSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          match.profile.name,
                          style: GoogleFonts.dmSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        if (last != null)
                          Text(
                            _formatTime(last.timestamp),
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              color: hasUnread
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                              fontWeight: hasUnread
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      last != null
                          ? (last.senderId == 'me'
                              ? 'You: ${last.text}'
                              : last.text)
                          : 'Say hello! 👋',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: hasUnread
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                        fontWeight: hasUnread
                            ? FontWeight.w500
                            : FontWeight.w400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }
}

// ── Chat view ─────────────────────────────────────────────

class _ChatView extends StatefulWidget {
  final Match match;
  final VoidCallback onBack;
  final ValueChanged<String> onMessageSent;

  const _ChatView({
    super.key,
    required this.match,
    required this.onBack,
    required this.onMessageSent,
  });

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _isTyping = false;

  static const List<String> _quickReplies = [
    'Hey! 👋',
    'Where are you?',
    'Want to dance? 💃',
    'Meet at the bar?',
    'This set is 🔥',
  ];

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _send() {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    _inputCtrl.clear();
    setState(() => _isTyping = true);
    widget.onMessageSent(text);
    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _isTyping = false);
    });
  }

  void _scrollToBottom() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.match.profile;

    return Column(
      children: [
        // ── Header
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: widget.onBack,
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    size: 20, color: AppColors.textPrimary),
              ),
              const SizedBox(width: 12),
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: brandGradient,
                ),
                padding: const EdgeInsets.all(2),
                child: ClipOval(
                  child: Image.network(
                    p.photoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.surfaceVariant,
                      alignment: Alignment.center,
                      child: Text(p.name[0],
                          style: GoogleFonts.dmSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(right: 5),
                          decoration: const BoxDecoration(
                            color: AppColors.like,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Text(
                          'At ${p.location}',
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on_rounded,
                        size: 12, color: AppColors.primary),
                    const SizedBox(width: 3),
                    Text(
                      p.distance,
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Messages
        Expanded(
          child: ListView.builder(
            controller: _scrollCtrl,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            itemCount:
                widget.match.messages.length + (_isTyping ? 1 : 0),
            itemBuilder: (_, i) {
              if (_isTyping && i == widget.match.messages.length) {
                return _TypingBubble(name: p.name);
              }
              final msg = widget.match.messages[i];
              return _MessageBubble(
                message: msg,
                isMe: msg.senderId == 'me',
              );
            },
          ),
        ),

        // ── Quick replies
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _quickReplies.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () {
                _inputCtrl.text = _quickReplies[i];
                _send();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Text(
                  _quickReplies[i],
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // ── Input bar
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: const Border(
              top: BorderSide(color: AppColors.divider, width: 1),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: TextField(
                    controller: _inputCtrl,
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Say something…',
                      hintStyle: GoogleFonts.dmSans(
                        color: AppColors.textMuted,
                        fontSize: 15,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 12),
                    ),
                    onSubmitted: (_) => _send(),
                    textInputAction: TextInputAction.send,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _send,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: brandGradient,
                    shape: BoxShape.circle,
                    boxShadow:
                        glowShadow(AppColors.primary, intensity: 0.5),
                  ),
                  child: const Icon(Icons.send_rounded,
                      color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final Message message;
  final bool isMe;

  const _MessageBubble({required this.message, required this.isMe});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: 10,
        left: isMe ? 60 : 0,
        right: isMe ? 0 : 60,
      ),
      child: Align(
        alignment:
            isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 11),
              decoration: BoxDecoration(
                gradient: isMe ? brandGradient : null,
                color: isMe ? null : AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isMe ? 18 : 4),
                  bottomRight: Radius.circular(isMe ? 4 : 18),
                ),
                boxShadow: isMe
                    ? glowShadow(AppColors.primary, intensity: 0.35)
                    : softShadow,
              ),
              child: Text(
                message.text,
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  color: isMe ? Colors.white : AppColors.textPrimary,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _formatTime(message.timestamp),
              style: GoogleFonts.dmSans(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _TypingBubble extends StatefulWidget {
  final String name;
  const _TypingBubble({required this.name});

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _dot1, _dot2, _dot3;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 900))
      ..repeat();
    _dot1 = _bounceAnim(0.0);
    _dot2 = _bounceAnim(0.15);
    _dot3 = _bounceAnim(0.30);
  }

  Animation<double> _bounceAnim(double delay) => TweenSequence([
        TweenSequenceItem(
            tween: Tween(begin: 0.0, end: -6.0), weight: 25.0),
        TweenSequenceItem(
            tween: Tween(begin: -6.0, end: 0.0), weight: 25.0),
        TweenSequenceItem(
            tween: ConstantTween(0.0), weight: 50.0),
      ]).animate(CurvedAnimation(
        parent: _ctrl,
        curve: Interval(delay, delay + 0.6, curve: Curves.easeInOut),
      ));

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, right: 60),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(4),
              bottomRight: Radius.circular(18),
            ),
            boxShadow: softShadow,
          ),
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Dot(offset: _dot1.value),
                const SizedBox(width: 4),
                _Dot(offset: _dot2.value),
                const SizedBox(width: 4),
                _Dot(offset: _dot3.value),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final double offset;
  const _Dot({required this.offset});

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, offset),
      child: Container(
        width: 7,
        height: 7,
        decoration: const BoxDecoration(
          color: AppColors.textMuted,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  PROFILE TAB
// ─────────────────────────────────────────────────────────────

class _ProfileTab extends StatefulWidget {
  final int pingsSent;
  final int matchCount;

  const _ProfileTab({required this.pingsSent, required this.matchCount});

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  bool _editing = false;

  final _nameCtrl = TextEditingController();
  final _ageCtrl  = TextEditingController();
  final _bioCtrl  = TextEditingController(
      text: 'Here for the music and whoever it leads me to 🎶');
  String _gender = 'Prefer not to say';
  final Set<String> _tags = {'Night owl', 'Music lover', 'Adventurous'};
  bool _showOnRadar  = true;
  bool _acceptPings  = true;

  @override
  void initState() {
    super.initState();
    _loadFirebaseUser();
  }

  void _loadFirebaseUser() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _nameCtrl.text = user.displayName ?? '';

      FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get()
          .then((doc) {
        if (mounted && doc.exists) {
          final data = doc.data()!;
          setState(() {
            if (data['age'] != null) {
              _ageCtrl.text = '${data['age']}';
            }
            if (data['gender'] != null) {
              _gender = data['gender'] as String;
            }
            if (data['vibeTags'] != null) {
              _tags
                ..clear()
                ..addAll(List<String>.from(data['vibeTags'] as List));
            }
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── Profile header
          SliverToBoxAdapter(child: _buildHeader()),

          // ── Stats row
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: _buildStatsRow(),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 20)),

          // ── Profile details
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Profile Details',
                          style: GoogleFonts.dmSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () =>
                              setState(() => _editing = !_editing),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              gradient: _editing ? null : brandGradient,
                              color: _editing
                                  ? AppColors.surfaceVariant
                                  : null,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _editing ? 'Save' : 'Edit',
                              style: GoogleFonts.dmSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _editing
                                    ? AppColors.textSecondary
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (_editing) ...[
                      AppTextField(
                          label: 'Name',
                          hint: 'Your name',
                          controller: _nameCtrl),
                      const SizedBox(height: 14),
                      AppTextField(
                          label: 'Age',
                          hint: 'e.g. 25',
                          controller: _ageCtrl,
                          keyboardType: TextInputType.number),
                      const SizedBox(height: 14),
                      AppTextField(
                          label: 'Bio',
                          hint:
                              'Tell people who you are tonight...',
                          controller: _bioCtrl,
                          maxLines: 3),
                    ] else ...[
                      _InfoRow(
                          icon: Icons.person_outline_rounded,
                          label: 'Name',
                          value: _nameCtrl.text),
                      const SizedBox(height: 12),
                      _InfoRow(
                          icon: Icons.cake_outlined,
                          label: 'Age',
                          value: _ageCtrl.text),
                      const SizedBox(height: 12),
                      _InfoRow(
                          icon: Icons.wc_rounded,
                          label: 'Gender',
                          value: _gender),
                      const SizedBox(height: 12),
                      _InfoRow(
                          icon: Icons.edit_note_rounded,
                          label: 'Bio',
                          value: _bioCtrl.text),
                    ],
                  ],
                ),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 16)),

          // ── Vibe tags
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Your Vibe Tags',
                          style: GoogleFonts.dmSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_tags.length}/5',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          kPersonalityTags.take(15).map((tag) {
                        final sel = _tags.contains(tag);
                        final dis = !sel && _tags.length >= 5;
                        return Opacity(
                          opacity: dis ? 0.4 : 1.0,
                          child: TagChip(
                            label: tag,
                            selected: sel,
                            onTap: dis
                                ? null
                                : () => setState(() => sel
                                    ? _tags.remove(tag)
                                    : _tags.add(tag)),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 16)),

          // ── Visibility settings
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Visibility',
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _ToggleRow(
                      label: 'Show on radar',
                      subtitle: 'Let others discover you',
                      value: _showOnRadar,
                      onChanged: (v) =>
                          setState(() => _showOnRadar = v),
                    ),
                    const Divider(height: 24),
                    _ToggleRow(
                      label: 'Accept pings',
                      subtitle: 'Receive likes from others',
                      value: _acceptPings,
                      onChanged: (v) =>
                          setState(() => _acceptPings = v),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 16)),

          // ── Venue info
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1A0035), Color(0xFF2D0050)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: glowShadow(AppColors.primary,
                      intensity: 0.4),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.nightlife_rounded,
                          color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'VOID Nightclub',
                            style: GoogleFonts.dmSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Floor 2 · Zone B · 312 people inside',
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color:
                            AppColors.like.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.like,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'LIVE',
                            style: GoogleFonts.dmSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.like,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 16)),

          // ── Log out
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: OutlineButton(
                label: 'Log out',
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      PageRouteBuilder(
                        pageBuilder: (_, a, __) => const SplashScreen(),
                        transitionsBuilder: (_, a, __, child) =>
                            FadeTransition(opacity: a, child: child),
                        transitionDuration: const Duration(milliseconds: 400),
                      ),
                      (route) => false,
                    );
                  }
                },
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0D0020), Color(0xFF1F0040)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          // ── Main column content
          Column(
            children: [
              // Avatar
              Stack(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: brandGradient,
                      boxShadow: glowShadow(AppColors.primary),
                    ),
                    padding: const EdgeInsets.all(3),
                    child: ClipOval(
                      child: Container(
                        color: AppColors.surfaceVariant,
                        alignment: Alignment.center,
                        child: Text(
                          _nameCtrl.text.isNotEmpty
                              ? _nameCtrl.text[0].toUpperCase()
                              : 'U',
                          style: GoogleFonts.dmSans(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        gradient: brandGradient,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0xFF0D0020), width: 2.5),
                      ),
                      child: const Icon(Icons.camera_alt_rounded,
                          color: Colors.white, size: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'Your Name',
                style: GoogleFonts.dmSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: AppColors.like,
                      shape: BoxShape.circle,
                      boxShadow: glowShadow(AppColors.like, intensity: 0.8),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Active now · VOID Nightclub',
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                ],
              ),
            ],
          ),
          // ── Settings button top-right
          Positioned(
            top: 0, right: 0,
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                PageRouteBuilder(
                  pageBuilder: (_, a, __) => const SettingsScreen(),
                  transitionsBuilder: (_, a, __, child) =>
                      FadeTransition(opacity: a, child: child),
                  transitionDuration: const Duration(milliseconds: 300),
                ),
              ),
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border2),
                ),
                child: const Icon(Icons.settings_rounded,
                    color: AppColors.t2, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: softShadow,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Row(
        children: [
          _StatItem(value: '${widget.pingsSent}', label: 'Pings sent'),
          Container(width: 1, height: 36, color: AppColors.divider),
          _StatItem(
              value: '${widget.matchCount}', label: 'Matches'),
          Container(width: 1, height: 36, color: AppColors.divider),
          const _StatItem(value: '312', label: 'In venue'),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  const _StatItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          ShaderMask(
            shaderCallback: (b) => brandGradient.createShader(b),
            child: Text(
              value,
              style: GoogleFonts.dmSans(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value.isEmpty ? '—' : value,
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  )),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  )),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.primary,
          activeTrackColor: AppColors.primary.withValues(alpha: 0.3),
        ),
      ],
    );
  }
}
