import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'settings_screen.dart';
import 'splash_screen.dart';

// ─────────────────────────────────────────────────────────
//  PROFILE SCREEN v3.3
//  - Settings gear in top-right corner (not in tab bar)
//  - Staggered CardEntranceAnimation on sections
//  - No ClubStatus anywhere
// ─────────────────────────────────────────────────────────
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _openSettings(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, __) => const SettingsScreen(),
        transitionsBuilder: (_, a, __, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1), end: Offset.zero,
          ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 380),
      ),
    );
  }

  void _logout(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const SplashScreen(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(
            opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      showFullScene: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: CustomScrollView(slivers: [

          // ── Hero section (gradient bg, avatar, name) ──
          SliverToBoxAdapter(child: _buildHero(context)),

          // ── Stats row ──
          SliverToBoxAdapter(child: _buildStats()),

          // ── Cards with staggered entrance ──
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: CardEntranceAnimation(index: 0, child: _buildDetails()))),

          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 0),
            child: CardEntranceAnimation(index: 1, child: _buildTags()))),

          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 0),
            child: CardEntranceAnimation(index: 2, child: _buildVisibility()))),

          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 0),
            child: CardEntranceAnimation(index: 3, child: _buildVenue()))),

          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 28),
            child: CardEntranceAnimation(
              index: 4,
              child: GhostButton(
                label: 'Log out',
                onPressed: () => _logout(context),
              ),
            ))),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ]),
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF060010), Color(0xFF130028)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          // Settings gear — top right corner
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 8, 14, 0),
            child: Align(
              alignment: Alignment.centerRight,
              child: MicroTapScale(
                onTap: () => _openSettings(context),
                child: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.card.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border2),
                  ),
                  child: const Icon(
                    Icons.settings_outlined,
                    size: 19,
                    color: AppColors.t2,
                  ),
                ),
              ),
            ),
          ),

          // Avatar + name
          const SizedBox(height: 8),
          const ProfileAvatar(initial: 'A', size: 90, glow: true),
          const SizedBox(height: 12),
          Text('Alex', style: GoogleFonts.outfit(
              fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 6),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 6, height: 6, margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                    color: AppColors.like, shape: BoxShape.circle,
                    boxShadow: [BoxShadow(
                        color: AppColors.like.withValues(alpha: 0.8), blurRadius: 6)])),
            Text('Active now · VOID Nightclub', style: GoogleFonts.dmSans(
                fontSize: 13, color: Colors.white.withValues(alpha: 0.42))),
          ]),
          const SizedBox(height: 18),
        ]),
      ),
    );
  }

  Widget _buildStats() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.7),
        border: const Border(
          top: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: const Row(children: [
        StatCard(value: '12', label: 'Pings sent'),
        StatCard(value: '3', label: 'Matches'),
        StatCard(value: '312', label: 'In venue'),
      ]),
    );
  }

  Widget _buildDetails() {
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionHeader(title: 'PROFILE DETAILS'),
        const SizedBox(height: 14),
        _row(Icons.person_outline_rounded, 'Name', 'Alex, 25'),
        const SizedBox(height: 12),
        _row(Icons.place_outlined, 'Location', 'Floor 2 · Zone B'),
        const SizedBox(height: 12),
        _row(Icons.edit_outlined, 'Bio',
            'Here for the music and whoever it leads me to 🎶'),
      ]),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 34, height: 34,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 16, color: AppColors.primary.withValues(alpha: 0.8)),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label.toUpperCase(), style: GoogleFonts.outfit(
            fontSize: 10, fontWeight: FontWeight.w700,
            color: AppColors.t3, letterSpacing: 0.6)),
        const SizedBox(height: 2),
        Text(value, style: GoogleFonts.dmSans(
            fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.t1)),
      ])),
    ]);
  }

  Widget _buildTags() {
    const selected = ['Night owl', 'Music lover', 'Adventurous'];
    const all = ['Night owl', 'Music lover', 'Adventurous', 'Dancer', 'Chill vibes', 'Outgoing'];
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const SectionHeader(title: 'VIBE TAGS'),
          const Spacer(),
          Text('${selected.length}/5', style: GoogleFonts.dmSans(
              fontSize: 12, color: AppColors.t3)),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 7, runSpacing: 7,
          children: all.map((t) => TagChip(
              label: t,
              selected: selected.contains(t))).toList()),
      ]),
    );
  }

  Widget _buildVisibility() {
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionHeader(title: 'VISIBILITY'),
        const SizedBox(height: 12),
        _toggle('Show on radar', 'Let others discover you', true),
        const NeonDivider(),
        _toggle('Accept pings', 'Receive likes from others', true),
      ]),
    );
  }

  Widget _toggle(String label, String sub, bool value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: GoogleFonts.outfit(
              fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.t1)),
          Text(sub, style: GoogleFonts.dmSans(
              fontSize: 12, color: AppColors.t3)),
        ])),
        Container(
          width: 44, height: 24, decoration: BoxDecoration(
            gradient: value ? brandGradient : null,
            color: value ? null : AppColors.cardHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: value
                ? Colors.transparent : AppColors.border),
          ),
          child: Align(
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 20, height: 20,
              margin: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: Colors.white),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildVenue() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0A0020), Color(0xFF160038)]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.28)),
        boxShadow: [BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.1),
            blurRadius: 30, spreadRadius: 2)],
      ),
      child: Row(children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(13)),
          child: Icon(Icons.music_note_rounded,
              color: AppColors.primary.withValues(alpha: 0.8), size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('VOID Nightclub', style: GoogleFonts.outfit(
              fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
          Text('Floor 2 · Zone B · 312 inside', style: GoogleFonts.dmSans(
              fontSize: 12, color: Colors.white.withValues(alpha: 0.42))),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.like.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Container(width: 5, height: 5, margin: const EdgeInsets.only(right: 5),
                decoration: const BoxDecoration(
                    color: AppColors.like, shape: BoxShape.circle)),
            Text('LIVE', style: GoogleFonts.outfit(
                fontSize: 11, fontWeight: FontWeight.w700,
                color: AppColors.like)),
          ]),
        ),
      ]),
    );
  }
}
