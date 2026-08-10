import 'package:flutter/material.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import '../widgets/toast_system.dart';

// ─────────────────────────────────────────────────────────
//  DISCOVER SCREEN v3.2
//  - Fixed layout: card stack fills available space,
//    action buttons sit flush below cards, no dead space
//  - Removed ClubStatusBadge / ClubStatus entirely
//  - Heart, X, Star buttons always visible below cards
// ─────────────────────────────────────────────────────────
class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _ctrl = CardSwiperController();
  final _profiles = List<Profile>.from(kMockProfiles);
  bool _empty = false;
  bool _showMatch = false;
  String _matchName = '', _matchInitial = '';

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  bool _onSwipe(int prev, int? next, CardSwiperDirection dir) {
    if (dir == CardSwiperDirection.right && prev < _profiles.length) {
      if (prev % 2 == 0) {
        setState(() {
          _showMatch = true;
          _matchName = _profiles[prev].name;
          _matchInitial = _profiles[prev].initial;
        });
        AppToasts.showMatch(context, _profiles[prev].name);
      }
    }
    if (next == null) setState(() => _empty = true);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    // Nav bar height: ~72px pill + bottom safe area
    final navHeight = 72.0 + MediaQuery.of(context).padding.bottom + 8;

    return AnimatedClubBackground(
      showFullScene: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(children: [
          SafeArea(
            bottom: false,
            child: Column(children: [
              // ── Top bar
              _buildTopBar(context),

              // ── Card stack — constrained height, not Expanded
              // This gives a fixed height to cards so buttons always show
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                  child: _empty
                      ? _EmptyState(onReset: () => setState(() => _empty = false))
                      : CardSwiper(
                          controller: _ctrl,
                          cardsCount: _profiles.length,
                          numberOfCardsDisplayed:
                              _profiles.length >= 3 ? 3 : _profiles.length,
                          backCardOffset: const Offset(0, 28),
                          scale: 0.93,
                          padding: EdgeInsets.zero,
                          allowedSwipeDirection:
                              const AllowedSwipeDirection.only(left: true, right: true),
                          onSwipe: _onSwipe,
                          cardBuilder: (ctx, idx, pctX, pctY) =>
                              CardEntranceAnimation(
                                index: idx,
                                child: _ProfileCard(
                                  profile: _profiles[idx],
                                  percentX: pctX,
                                ),
                              ),
                        ),
                ),
              ),

              // ── Action buttons: X  ★  ♥  — always visible, tight below cards
              if (!_empty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // X — skip / nope
                      _ActionBtn(
                        onTap: () => _ctrl.swipe(CardSwiperDirection.left),
                        icon: Icons.close_rounded,
                        color: AppColors.nope,
                        size: 58,
                      ),
                      // ★ — super ping
                      _ActionBtn(
                        onTap: () => _ctrl.swipe(CardSwiperDirection.top),
                        icon: Icons.star_rounded,
                        color: AppColors.accent,
                        size: 48,
                      ),
                      // ♥ — like / ping
                      _ActionBtn(
                        onTap: () => _ctrl.swipe(CardSwiperDirection.right),
                        icon: Icons.favorite_rounded,
                        color: AppColors.like,
                        size: 58,
                      ),
                    ],
                  ),
                ),

              // Space for floating glass nav bar
              SizedBox(height: navHeight),
            ]),
          ),

          // ── Match celebration overlay (full-screen)
          if (_showMatch)
            MatchCelebrationOverlay(
              profileName: _matchName,
              profileInitial: _matchInitial,
              onChat: () => setState(() => _showMatch = false),
              onDismiss: () => setState(() => _showMatch = false),
            ),
        ]),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
      child: Row(children: [
        const NeonLogoSmall(),
        const Spacer(),
        // Live count pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.like.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.like.withValues(alpha: 0.25)),
          ),
          child: Row(children: [
            Container(
              width: 6, height: 6,
              margin: const EdgeInsets.only(right: 5),
              decoration: BoxDecoration(
                color: AppColors.like, shape: BoxShape.circle,
                boxShadow: neonGlow(AppColors.like, intensity: 0.8),
              ),
            ),
            Text('312 nearby', style: GoogleFonts.outfit(
                fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.like)),
          ]),
        ),
        const SizedBox(width: 8),
        MicroTapScale(
          child: Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(Icons.tune_rounded, color: AppColors.t3, size: 20),
          ),
        ),
      ]),
    );
  }
}

// ── Profile card — no ClubStatus ─────────────────────────
class _ProfileCard extends StatelessWidget {
  final Profile profile;
  final double percentX;

  const _ProfileCard({required this.profile, required this.percentX});

  static const _gradients = [
    [Color(0xFF0F0028), Color(0xFF7B61FF)],
    [Color(0xFF200010), Color(0xFFFF3D81)],
    [Color(0xFF001A28), Color(0xFF00E5FF)],
    [Color(0xFF140030), Color(0xFF9B59FF)],
    [Color(0xFF250010), Color(0xFFFF6BAA)],
  ];

  @override
  Widget build(BuildContext context) {
    final likeA = (percentX / 100).clamp(0.0, 1.0);
    final nopeA = (-percentX / 100).clamp(0.0, 1.0);
    final gIdx = profile.id.hashCode.abs() % _gradients.length;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          ...neonGlow(AppColors.primary, intensity: 0.14),
          BoxShadow(color: Colors.black.withValues(alpha: 0.65),
              blurRadius: 40, offset: const Offset(0, 16)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(fit: StackFit.expand, children: [
          // Background gradient
          Container(decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _gradients[gIdx],
              begin: Alignment.topLeft, end: Alignment.bottomRight),
          )),
          // Photo
          Image.network(profile.photoUrl, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Center(
              child: Text(profile.initial, style: GoogleFonts.outfit(
                fontSize: 90, fontWeight: FontWeight.w800,
                color: Colors.white.withValues(alpha: 0.10))),
            )),
          // Gradient overlay
          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Colors.transparent, Colors.transparent,
                     Color(0xAA000000), Color(0xF2000000)],
            stops: [0.0, 0.38, 0.65, 1.0]))),



          // Distance tag
          Positioned(top: 18, right: 18,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.near_me_rounded, size: 11, color: Colors.white70),
                const SizedBox(width: 3),
                Text(profile.distance, style: GoogleFonts.dmSans(
                    fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w500)),
              ]),
            )),

          // PING stamp
          if (likeA > 0.01)
            Positioned(top: 56, left: 20,
              child: Opacity(opacity: likeA,
                child: Transform.rotate(angle: -0.20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.like, width: 2.5),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: neonGlow(AppColors.like, intensity: likeA),
                    ),
                    child: Text('PING', style: GoogleFonts.outfit(
                      fontSize: 28, fontWeight: FontWeight.w800,
                      color: AppColors.like, letterSpacing: 1.5)),
                  )))),

          // SKIP stamp
          if (nopeA > 0.01)
            Positioned(top: 56, right: 20,
              child: Opacity(opacity: nopeA,
                child: Transform.rotate(angle: 0.20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.nope, width: 2.5),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: neonGlow(AppColors.nope, intensity: nopeA),
                    ),
                    child: Text('SKIP', style: GoogleFonts.outfit(
                      fontSize: 28, fontWeight: FontWeight.w800,
                      color: AppColors.nope, letterSpacing: 1.5)),
                  )))),

          // Bottom info panel
          Positioned(bottom: 0, left: 0, right: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${profile.name}, ${profile.age}', style: GoogleFonts.outfit(
                  fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 5),
                Row(children: [
                  const Icon(Icons.place_outlined, color: Colors.white54, size: 14),
                  const SizedBox(width: 3),
                  Text(profile.location, style: GoogleFonts.dmSans(
                      fontSize: 13, color: Colors.white54)),
                ]),
                const SizedBox(height: 9),
                Text(profile.bio, style: GoogleFonts.dmSans(
                  fontSize: 14, color: Colors.white.withValues(alpha: 0.82), height: 1.42),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 6,
                  children: profile.tags.map((t) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.20))),
                    child: Text(t, style: GoogleFonts.outfit(
                      fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white)),
                  )).toList()),
              ]),
            )),
        ]),
      ),
    );
  }
}

// ── Action button with press animation ───────────────────
class _ActionBtn extends StatefulWidget {
  final VoidCallback onTap;
  final IconData icon;
  final Color color;
  final double size;

  const _ActionBtn({
    required this.onTap, required this.icon,
    required this.color, required this.size,
  });

  @override
  State<_ActionBtn> createState() => _ActionBtnState();
}

class _ActionBtnState extends State<_ActionBtn>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 110));
    _scale = Tween<double>(begin: 1.0, end: 0.86).animate(_ctrl);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) { _ctrl.reverse(); widget.onTap(); },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) => Transform.scale(scale: _scale.value, child: child),
        child: Container(
          width: widget.size, height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.card,
            border: Border.all(color: widget.color.withValues(alpha: 0.40), width: 1.5),
            boxShadow: neonGlow(widget.color, intensity: 0.30),
          ),
          child: Icon(widget.icon, color: widget.color, size: widget.size * 0.44),
        ),
      ),
    );
  }
}

// ── Empty state ──────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final VoidCallback onReset;
  const _EmptyState({required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 90, height: 90,
            decoration: BoxDecoration(
              color: AppColors.card, shape: BoxShape.circle,
              border: Border.all(color: AppColors.border2)),
            child: const Icon(Icons.people_outline_rounded, size: 44, color: AppColors.t3),
          ),
          const SizedBox(height: 22),
          Text("You've seen everyone!", style: GoogleFonts.outfit(
            fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.t1)),
          const SizedBox(height: 8),
          Text('New people arrive constantly. Check back soon.',
            style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.t2, height: 1.55),
            textAlign: TextAlign.center),
          const SizedBox(height: 28),
          GradientButton(label: 'See them again', onPressed: onReset, height: 50),
        ]),
      ),
    );
  }
}
