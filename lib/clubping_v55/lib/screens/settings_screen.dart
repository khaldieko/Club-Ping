// FILE: lib/screens/settings_screen.dart
// Settings Screen v5.5 — "The Lounge Back Room"
// screenSeed=2, same lounge personality as Profile.
// Signature: faint purple-cyan glow at the top — like recessed lighting.

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifMatches = true, _notifMessages = true, _notifNearby = false;
  bool _radar = true, _acceptPings = true, _incognito = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      screenSeed: 2,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(bottom: false, child: CustomScrollView(slivers: [
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Row(children: [
              MicroTapScale(
                onTap: () => Navigator.pop(context),
                child: Container(width: 42, height: 42,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    color: Colors.white.withOpacity(0.06),
                    border: Border.all(color: Colors.white.withOpacity(0.1))),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.t2))),
              const SizedBox(width: 14),
              Text('Settings', style: GoogleFonts.spaceGrotesk(
                fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.t1,
                letterSpacing: jitteredTracking(40, -0.3),
                shadows: neonTextGlow(AppColors.cyanWarm, intensity: 0.25))),
            ]))),
          // Signature: lounge recessed glow
          SliverToBoxAdapter(child: Container(
            height: 20,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Colors.transparent,
                AppColors.violet.withOpacity(0.04),
                AppColors.cyan.withOpacity(0.03),
                Colors.transparent,
              ], stops: const [0, 0.25, 0.75, 1])))),
          _section('Notifications', [
            _toggle('New matches', 'When someone pings you back', _notifMatches,
                (v) => setState(() => _notifMatches = v)),
            _toggle('New messages', 'Chat notifications', _notifMessages,
                (v) => setState(() => _notifMessages = v)),
            _toggle('Nearby alerts', 'People matching your type', _notifNearby,
                (v) => setState(() => _notifNearby = v)),
          ]),
          _section('Privacy', [
            _toggle('Show on radar', 'Appear on the venue map', _radar,
                (v) => setState(() => _radar = v)),
            _toggle('Accept pings', 'Receive likes from others', _acceptPings,
                (v) => setState(() => _acceptPings = v)),
            _toggle('Incognito mode', 'Browse without being seen', _incognito,
                (v) => setState(() => _incognito = v), color: AppColors.violet),
          ]),
          _section('Account', [
            _action('Edit profile', Icons.person_outline_rounded, AppColors.cyan, () {}),
            _action('Ping Store', Icons.bolt_rounded, AppColors.violet, () {}),
            _action('Data & Privacy', Icons.shield_outlined, AppColors.t2, () {}),
            _action('Delete account', Icons.delete_outline_rounded, AppColors.nope, () {}),
          ]),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ])));
  }

  Widget _section(String title, List<Widget> children) => SliverToBoxAdapter(
    child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(title.toUpperCase(), style: GoogleFonts.spaceGrotesk(
            fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.t3,
            letterSpacing: jitteredTracking(title.hashCode, 1.5)))),
        ClipRRect(borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.08))),
              child: Column(children: children.map((c) {
                final isLast = children.last == c;
                return Column(children: [
                  c,
                  if (!isLast) Divider(height: 1, color: Colors.white.withOpacity(0.06)),
                ]);
              }).toList())))),
      ])));

  Widget _toggle(String label, String sub, bool val, ValueChanged<bool> fn, {Color? color}) {
    final c = color ?? AppColors.cyan;
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: GoogleFonts.spaceGrotesk(
            fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.t1)),
          Text(sub, style: GoogleFonts.spaceGrotesk(fontSize: 12, color: AppColors.t3)),
        ])),
        GestureDetector(onTap: () => fn(!val),
          child: AnimatedContainer(duration: const Duration(milliseconds: 220),
            width: 46, height: 26,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(13),
              gradient: val ? LinearGradient(
                colors: [c, c.withOpacity(0.6)],
                begin: Alignment.centerLeft, end: Alignment.centerRight) : null,
              color: val ? null : Colors.white.withOpacity(0.08),
              boxShadow: val ? neonGlow(c, intensity: 0.4) : null),
            child: AnimatedAlign(duration: const Duration(milliseconds: 220),
              alignment: val ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(width: 20, height: 20,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white,
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4)]))))),
      ]));
  }

  Widget _action(String label, IconData icon, Color color, VoidCallback onTap) =>
    MicroTapScale(onTap: onTap,
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(children: [
          Container(width: 34, height: 34,
            decoration: BoxDecoration(color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: color)),
          const SizedBox(width: 12),
          Text(label, style: GoogleFonts.spaceGrotesk(
            fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.t1)),
          const Spacer(),
          const Icon(Icons.chevron_right_rounded, color: AppColors.t3, size: 18),
        ])));
}
