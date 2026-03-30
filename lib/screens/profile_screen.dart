// FILE: lib/screens/profile_screen.dart
// Profile Screen v5.5 — "The Lounge"
// screenSeed=2: soft cyan-teal personality, faint mid-screen fog.
// Signature: ultra-subtle DJ booth ambient glow between stats and details.

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../models/models.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'settings_screen.dart';
import 'splash_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  final _nameCtrl = TextEditingController(text: 'Alex');
  final _bioCtrl  = TextEditingController(text: 'Here for the music and whoever it leads me to 🎶');
  final Set<String> _tags = {'Night owl', 'Music lover', 'Adventurous'};
  bool _radar = true, _pings = true, _editing = false;
  File? _localPhoto;
  bool _uploadingPhoto = false;
  late final AnimationController _holoCtrl;

  @override void initState() {
    super.initState();
    _holoCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  }

  @override void dispose() { _nameCtrl.dispose(); _bioCtrl.dispose(); _holoCtrl.dispose(); super.dispose(); }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery, imageQuality: 85);
    if (picked == null || !mounted) return;
    setState(() {
      _localPhoto = File(picked.path);
      _uploadingPhoto = false;
    });
  }

  Widget _buildHoloAvatarFallback() {
    return AnimatedBuilder(
      animation: _holoCtrl,
      builder: (_, __) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF0D0828),
              Color.lerp(const Color(0xFF0A0025), AppColors.violet,
                  0.06 + 0.04 * math.sin(_holoCtrl.value * math.pi * 2))!,
              const Color(0xFF05001A),
            ],
            begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: Center(
          child: ShaderMask(
            shaderCallback: (b) => LinearGradient(
              colors: [
                AppColors.cyan.withValues(alpha: 0.22 + 0.06 * math.sin(_holoCtrl.value * math.pi * 2)),
                AppColors.violet.withValues(alpha: 0.10),
              ],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ).createShader(b),
            child: Text('A', style: GoogleFonts.spaceGrotesk(
              fontSize: 48, fontWeight: FontWeight.w800, color: Colors.white)),
          ))));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      screenSeed: 2, // lounge
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: CustomScrollView(slivers: [
          SliverToBoxAdapter(child: _buildHero()),
          SliverToBoxAdapter(child: _buildStats()),
          // DJ booth ambient signature — ultra-subtle glow between stats & details
          SliverToBoxAdapter(child: _buildDJBoothSignature()),
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: CardEntranceAnimation(index: 0, child: _buildDetails()))),
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: CardEntranceAnimation(index: 1, child: _buildTags()))),
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: CardEntranceAnimation(index: 2, child: _buildVenueCard()))),
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
            child: CardEntranceAnimation(index: 3, child: _buildActions()))),
        ]),
      ),
    );
  }

  // DJ booth ambient glow — the signature of the lounge
  Widget _buildDJBoothSignature() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(seconds: 3),
      builder: (_, v, __) => Container(
        height: 28,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            Colors.transparent,
            AppColors.cyan.withOpacity(0.04 * v),
            AppColors.violet.withOpacity(0.03 * v),
            Colors.transparent,
          ], stops: const [0, 0.3, 0.7, 1])),
        child: Center(child: Text('— LOUNGE —', style: GoogleFonts.spaceGrotesk(
          fontSize: 9, fontWeight: FontWeight.w600,
          color: AppColors.t3.withOpacity(0.4 * v),
          letterSpacing: 2.5)))));
  }

  Widget _buildHero() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 60, 22, 28),
      child: Column(children: [
        GestureDetector(
          onTap: _pickPhoto,
          child: Stack(alignment: Alignment.center, children: [
            // Neon ring + glow halo
            Container(width: 118, height: 118,
              decoration: BoxDecoration(shape: BoxShape.circle,
                boxShadow: neonGlow(AppColors.cyan, intensity: 0.55))),
            Container(width: 108, height: 108,
              decoration: const BoxDecoration(shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppColors.cyan, AppColors.magenta, AppColors.violet],
                  begin: Alignment.topLeft, end: Alignment.bottomRight)),
              padding: const EdgeInsets.all(2.5),
              child: ClipOval(
                child: _localPhoto != null
                    ? Image.file(_localPhoto!, width: 103, height: 103, fit: BoxFit.cover)
                    : CachedNetworkImage(
                        imageUrl: '',
                        width: 103, height: 103,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => _buildHoloAvatarFallback(),
                        placeholder: (_, __) => _buildHoloAvatarFallback(),
                      ))),
            Positioned(right: 0, bottom: 0, child: Container(width: 34, height: 34,
              decoration: BoxDecoration(shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [AppColors.magenta, AppColors.violet]),
                boxShadow: neonGlow(AppColors.magenta, intensity: 0.55),
                border: Border.all(color: AppColors.bg, width: 2.5)),
              child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16))),
          ]),
        ),
        const SizedBox(height: 14),
        Text(_nameCtrl.text.isEmpty ? 'Your Name' : _nameCtrl.text,
          style: GoogleFonts.spaceGrotesk(fontSize: 24, fontWeight: FontWeight.w800,
            color: AppColors.t1,
            letterSpacing: jitteredTracking(30, -0.2),
            shadows: neonTextGlow(AppColors.cyan, intensity: 0.3))),
        const SizedBox(height: 5),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: 6, height: 6, margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(color: AppColors.green, shape: BoxShape.circle,
              boxShadow: neonGlow(AppColors.green, intensity: 0.6))),
          Text('Active now · VOID Nightclub',
            style: GoogleFonts.spaceGrotesk(fontSize: 13, color: AppColors.t2)),
        ]),
        const SizedBox(height: 16),
        MicroTapScale(
          onTap: () => Navigator.push(context, PageRouteBuilder(
            pageBuilder: (_, a, __) => const SettingsScreen(),
            transitionsBuilder: (_, a, __, child) => SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
                  .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
              child: child),
            transitionDuration: const Duration(milliseconds: 350))),
          child: ClipRRect(borderRadius: BorderRadius.circular(14),
            child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.10))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.settings_outlined, size: 16, color: AppColors.t2),
                  const SizedBox(width: 7),
                  Text('Settings', style: GoogleFonts.spaceGrotesk(
                    fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.t2)),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.t3),
                ])))),
        ),
      ]),
    );
  }

  Widget _buildStats() => ClipRect(child: BackdropFilter(
    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        border: Border.symmetric(horizontal: BorderSide(color: Colors.white.withOpacity(0.06)))),
      child: Row(children: [
        const StatCard(value: '12', label: 'Pings sent'),
        Container(width: 1, height: 36, color: Colors.white.withOpacity(0.08)),
        const StatCard(value: '3', label: 'Matches'),
        Container(width: 1, height: 36, color: Colors.white.withOpacity(0.08)),
        const StatCard(value: '312', label: 'In venue'),
      ]))));

  Widget _buildDetails() => ClipRRect(borderRadius: BorderRadius.circular(20),
    child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.10))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Profile', style: GoogleFonts.spaceGrotesk(
              fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.t1)),
            const Spacer(),
            MicroTapScale(
              onTap: () => setState(() => _editing = !_editing),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  gradient: _editing ? null : const LinearGradient(
                    colors: [AppColors.cyan, AppColors.violet],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                  color: _editing ? Colors.white.withOpacity(0.06) : null,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: _editing ? null : neonGlow(AppColors.cyan, intensity: 0.3)),
                child: Text(_editing ? 'Save' : 'Edit', style: GoogleFonts.spaceGrotesk(
                  fontSize: 13, fontWeight: FontWeight.w700,
                  color: _editing ? AppColors.t2 : Colors.white)))),
          ]),
          const SizedBox(height: 14),
          if (_editing) ...[
            _inpField('Name', _nameCtrl),
            const SizedBox(height: 12),
            _inpField('Bio', _bioCtrl, maxLines: 3),
          ] else ...[
            _row(Icons.person_outline_rounded, 'Name', _nameCtrl.text),
            const SizedBox(height: 10),
            _row(Icons.edit_note_rounded, 'Bio', _bioCtrl.text),
          ],
        ]))));

  Widget _inpField(String label, TextEditingController c, {int maxLines = 1}) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label.toUpperCase(), style: GoogleFonts.spaceGrotesk(
        fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.t3, letterSpacing: 1)),
      const SizedBox(height: 6),
      TextField(controller: c, maxLines: maxLines,
        style: GoogleFonts.spaceGrotesk(fontSize: 14, color: AppColors.t1),
        decoration: InputDecoration(
          filled: true, fillColor: Colors.white.withOpacity(0.05),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppColors.cyan.withOpacity(0.3))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.white.withOpacity(0.08))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.cyan, width: 1.5)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12))),
    ]);

  Widget _row(IconData ic, String lbl, String val) =>
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 32, height: 32,
        decoration: BoxDecoration(
          color: AppColors.cyan.withOpacity(0.1), borderRadius: BorderRadius.circular(9)),
        child: Icon(ic, size: 16, color: AppColors.cyan)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(lbl, style: GoogleFonts.spaceGrotesk(
          fontSize: 10, color: AppColors.t3, fontWeight: FontWeight.w700, letterSpacing: 1)),
        Text(val.isEmpty ? '—' : val, style: GoogleFonts.spaceGrotesk(
          fontSize: 14, color: AppColors.t1, height: 1.4)),
      ])),
    ]);

  Widget _buildTags() => ClipRRect(borderRadius: BorderRadius.circular(20),
    child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.10))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Vibe Tags', style: GoogleFonts.spaceGrotesk(
              fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.t1)),
            const Spacer(),
            Text('${_tags.length}/3', style: GoogleFonts.spaceGrotesk(
              fontSize: 13, color: AppColors.t3)),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: kPersonalityTags.take(15).map((t) {
            final sel = _tags.contains(t);
            final dis = !sel && _tags.length >= 3;
            return Opacity(opacity: dis ? 0.35 : 1.0,
              child: TagChip(label: t, selected: sel,
                color: sel ? AppColors.magenta : null,
                onTap: dis ? null : () => setState(() => sel ? _tags.remove(t) : _tags.add(t))));
          }).toList()),
        ]))));

  Widget _buildVenueCard() => ClipRRect(borderRadius: BorderRadius.circular(20),
    child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            AppColors.cyan.withOpacity(0.08), AppColors.violet.withOpacity(0.06)],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cyan.withOpacity(0.22))),
        child: Row(children: [
          Container(width: 48, height: 48,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(colors: [AppColors.cyan, AppColors.violet],
                begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: const Icon(Icons.nightlife_rounded, color: Colors.white, size: 24)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('VOID Nightclub', style: GoogleFonts.spaceGrotesk(
              fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.t1)),
            Text('Floor 2 · Zone B · 312 inside',
              style: GoogleFonts.spaceGrotesk(fontSize: 12, color: AppColors.t2)),
          ])),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: AppColors.green.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.green.withOpacity(0.4))),
            child: Row(children: [
              Container(width: 5, height: 5, margin: const EdgeInsets.only(right: 5),
                decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle)),
              Text('LIVE', style: GoogleFonts.spaceGrotesk(
                fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.green)),
            ])),
        ]))));

  Widget _buildActions() => Column(children: [
    GhostButton(label: 'Log out',
      onPressed: () => Navigator.pushAndRemoveUntil(context,
        PageRouteBuilder(
          pageBuilder: (_, a, __) => const SplashScreen(),
          transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child)),
        (r) => false)),
  ]);
}
