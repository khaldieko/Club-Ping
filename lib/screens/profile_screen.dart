import 'dart:io';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../models/models.dart';
import '../models/venue.dart' show VenueModel;
import '../painters/club_painters.dart';
import '../state/current_user_provider.dart';
import '../state/venue_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'settings_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final VoidCallback? onOpenStore;
  final bool showOnRadar;
  final ValueChanged<bool>? onRadarChanged;
  const ProfileScreen({
    super.key,
    this.onOpenStore,
    this.showOnRadar = true,
    this.onRadarChanged,
  });
  @override ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with TickerProviderStateMixin {
  File? _localPhoto;
  static const int _weeklyMax = 9;

  late final AnimationController _holoCtrl;
  late final AnimationController _ringCtrl;
  late final AnimationController _lightningCtrl;

  @override
  void initState() {
    super.initState();
    _holoCtrl = AnimationController(vsync: this,
        duration: const Duration(seconds: 4))..repeat();
    _ringCtrl = AnimationController(vsync: this,
        duration: const Duration(seconds: 3))..repeat();
    _lightningCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 2800))..repeat();
  }

  @override
  void dispose() {
    _holoCtrl.dispose();
    _ringCtrl.dispose(); _lightningCtrl.dispose();
    super.dispose();
  }

  void _openSettings() => Navigator.push(context, PageRouteBuilder(
    pageBuilder: (_, a, __) => SettingsScreen(
        onOpenStore: widget.onOpenStore,
        initialShowOnRadar: widget.showOnRadar,
        onRadarChanged: widget.onRadarChanged),
    transitionsBuilder: (_, a, __, child) => SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
      child: child),
    transitionDuration: const Duration(milliseconds: 350)));

  void _openEditProfile() {
    final user = ref.read(currentUserProvider).value;
    if (user == null) return;
    Navigator.push(context, PageRouteBuilder(
      pageBuilder: (_, a, __) => _EditProfilePage(
        initialName:        user.displayName,
        initialBio:         user.bio,
        initialTags:        Set.from(user.vibeTags),
        initialPhoto:       _localPhoto,
        initialGender:      user.gender,
        initialShowGender:  user.showGender,
        initialOrientation: user.orientation,
        initialShowOrientation: user.showOrientation,
        onSave: (name, bio, tags, photo, gender, showGender, orientation, showOrientation) {
          if (photo != null) setState(() => _localPhoto = photo);
          final uid = FirebaseAuth.instance.currentUser?.uid;
          if (uid == null) return;
          _saveProfile(uid, name, bio, tags.toList(), photo,
              gender, showGender, orientation, showOrientation);
        }),
      transitionsBuilder: (_, a, __, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child),
      transitionDuration: const Duration(milliseconds: 320)));
  }

  Future<void> _saveProfile(
    String uid, String name, String bio, List<String> tags, File? photo,
    String gender, bool showGender, String orientation, bool showOrientation,
  ) async {
    String? newPhotoUrl;
    if (photo != null) {
      try {
        final storageRef = FirebaseStorage.instance.ref('photos/$uid/profile.jpg');
        await storageRef.putFile(photo);
        newPhotoUrl = await storageRef.getDownloadURL();
      } catch (_) {}
    }
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'displayName': name,
      'bio': bio,
      'vibeTags': tags,
      'gender': gender,
      'showGender': showGender,
      'orientation': orientation,
      'showOrientation': showOrientation,
      if (newPhotoUrl != null) 'photoUrl': newPhotoUrl,
    });
  }

  void _showReferralInfo() => showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      backgroundColor: const Color(0xFF0D001A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.cyan.withValues(alpha: 0.2))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ShaderMask(blendMode: BlendMode.srcIn,
            shaderCallback: (b) => const LinearGradient(
              colors: [AppColors.cyan, AppColors.magenta]).createShader(b),
            child: const Icon(Icons.bolt_rounded, size: 36)),
          const SizedBox(height: 12),
          Text('How Referrals Work', style: GoogleFonts.nunito(
              fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.t1)),
          const SizedBox(height: 14),
          _infoRow('⚡', 'Share your link with a friend'),
          _infoRow('📲', 'They sign up using your link'),
          _infoRow('🎉', 'You earn 3 pings · they get 5 bonus pings'),
          _infoRow('⚡', 'Everyone starts with 10 pings · tops up every 6h'),
          _infoRow('📅', 'Max 9 referral pings/week · resets Monday'),
          const SizedBox(height: 18),
          GradientButton(label: 'Got it', height: 44,
              onPressed: () => Navigator.pop(context)),
        ]),
      ),
    ),
  );

  Widget _infoRow(String emoji, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Text(emoji, style: const TextStyle(fontSize: 15)),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: GoogleFonts.nunito(
          fontSize: 13, color: AppColors.t2, height: 1.4))),
    ]),
  );

  Widget _buildHoloFallback(double size, String name) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return AnimatedBuilder(
      animation: _holoCtrl,
      builder: (_, __) {
        final pulse = math.sin(_holoCtrl.value * math.pi * 2);
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0D0828), Color(0xFF0A0025), Color(0xFF05001A)],
              begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Center(child: Text(initial,
            style: GoogleFonts.nunito(
              fontSize: size * 0.55, fontWeight: FontWeight.w800,
              foreground: Paint()..shader = LinearGradient(colors: [
                Color.lerp(AppColors.cyan, Colors.white, 0.3 + 0.1 * pulse)!,
                Color.lerp(AppColors.magenta, AppColors.violet, 0.4 + 0.1 * pulse)!,
              ], begin: Alignment.topLeft, end: Alignment.bottomRight)
              .createShader(Rect.fromLTWH(0, 0, size, size))))),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user           = ref.watch(currentUserProvider).value;
    final checkedInVenue = ref.watch(checkedInVenueProvider);

    final displayName        = user?.displayName ?? '';
    final bio                = user?.bio ?? '';
    final tags               = user?.vibeTags ?? <String>[];
    final referralCode       = user?.referralCode ?? '';
    final age                = user?.age ?? 0;
    final weeklyPingsEarned  = user?.referralPingsThisWeek ?? 0;
    final photoUrl           = user?.photoUrl ?? '';
    final link = referralCode.isNotEmpty
        ? 'yourlink.app/refer/$referralCode'
        : 'yourlink.app/refer/…';

    return AnimatedClubBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(children: [
          // ── Lightning background ────────────────────────────
          Positioned.fill(child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _lightningCtrl,
                builder: (_, __) => CustomPaint(
                  painter: _LightningBgPainter(_lightningCtrl.value)),
              ),
            ),
          )),

          // ── Content ────────────────────────────────────────
          SafeArea(
            child: LayoutBuilder(builder: (ctx, constraints) {
              final h = constraints.maxHeight;
              final avatarD = (h * 0.165).clamp(84.0, 118.0);
              final eqD    = avatarD + 50;
              final heroH  = h * 0.415;

              return Column(children: [

                // ══════════════════════════════════════════════
                //  HERO — avatar + name overlay
                // ══════════════════════════════════════════════
                SizedBox(height: heroH, child: Stack(children: [

                  // Violet header tint
                  Positioned.fill(child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.violet.withValues(alpha: 0.28),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  )),

                  // Spotlight beams
                  Positioned.fill(child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _ringCtrl,
                      builder: (_, __) => CustomPaint(
                        painter: _SpotlightPainter(_ringCtrl.value)),
                    ),
                  )),

                  // EQ + avatar
                  Positioned(
                    top: 0, left: 0, right: 0,
                    height: heroH * 0.76,
                    child: Center(child: RepaintBoundary(
                      child: SizedBox(
                        width: eqD + 12, height: eqD + 12,
                        child: Stack(alignment: Alignment.center, children: [
                          // Neon ring glow
                          AnimatedBuilder(
                            animation: _ringCtrl,
                            builder: (_, __) => CustomPaint(
                              painter: _NeonRingPainter(
                                t: _ringCtrl.value, avatarRadius: avatarD / 2)),
                          ),
                          // Avatar fills right up to the inner edge of the ring
                          // ring center = avatarRadius+16, ring half-stroke = 3 → inner = avatarRadius+13
                          ClipOval(
                            child: SizedBox(
                              width: avatarD + 26, height: avatarD + 26,
                              child: _localPhoto != null
                                ? Image.file(_localPhoto!, fit: BoxFit.cover)
                                : photoUrl.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: photoUrl,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) =>
                                            _buildHoloFallback(avatarD + 26, displayName),
                                        placeholder: (_, __) =>
                                            _buildHoloFallback(avatarD + 26, displayName))
                                    : _buildHoloFallback(avatarD + 26, displayName))),
                        ]),
                      ),
                    )),
                  ),

                  // Name + bio overlay
                  Positioned(
                    bottom: 0, left: 20, right: 20,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(children: [
                          TextSpan(
                            text: displayName.isEmpty ? 'Your Name' : displayName,
                            style: GoogleFonts.nunito(
                              fontSize: (h * 0.048).clamp(28.0, 40.0),
                              fontWeight: FontWeight.w900,
                              foreground: Paint()..shader = const LinearGradient(
                                colors: [Colors.white, AppColors.magenta],
                              ).createShader(
                                  const Rect.fromLTWH(0, 0, 220, 50)))),
                          TextSpan(
                            text: age > 0 ? '  $age' : '',
                            style: GoogleFonts.nunito(
                              fontSize: (h * 0.030).clamp(18.0, 26.0),
                              fontWeight: FontWeight.w500,
                              color: AppColors.t2)),
                        ]),
                      ),
                      const SizedBox(height: 4),
                      Text(bio.isEmpty ? 'Add a bio...' : bio,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunito(
                          fontSize: (h * 0.016).clamp(11.0, 14.0),
                          color: AppColors.t2.withValues(alpha: 0.85))),
                    ]),
                  ),
                ])),

                // ── Rest of content fills remaining space ──────
                Expanded(child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    children: [

                      const SizedBox(height: 14),

                      // ── Vibe tags (centered) ────────────────
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: tags.map((t) => _tagChip(t)).toList(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // ── Action buttons ───────────────────────
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(children: [
                          Expanded(child: _wideBtn(
                            Icons.settings_outlined, 'Settings',
                            _openSettings, false)),
                          const SizedBox(width: 10),
                          Expanded(child: _wideBtn(
                            Icons.edit_rounded, 'Edit Profile',
                            _openEditProfile, true)),
                        ]),
                      ),

                      const SizedBox(height: 12),

                      // ── Venue card ───────────────────────────
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: _venueCard(checkedInVenue)),

                      const SizedBox(height: 12),

                      // ── Referral card ────────────────────────
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: _referralCard(link, weeklyPingsEarned)),

                      const SizedBox(height: 16),

                    ],
                  ),
                )),
              ]);
            }),
          ),
        ]),
      ),
    );
  }

  // ── Vibe tag chip ──────────────────────────────────────
  Widget _tagChip(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      gradient: LinearGradient(colors: [
        AppColors.magenta.withValues(alpha: 0.14),
        AppColors.violet.withValues(alpha: 0.08),
      ]),
      border: Border.all(color: AppColors.magenta.withValues(alpha: 0.5))),
    child: Text(label, style: GoogleFonts.nunito(
      fontSize: 11, fontWeight: FontWeight.w600,
      color: AppColors.magenta)));

  // ── Wide action button ─────────────────────────────────
  Widget _wideBtn(IconData icon, String label, VoidCallback onTap, bool primary) {
    return MicroTapScale(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: primary ? const LinearGradient(
            colors: [AppColors.magenta, AppColors.violet],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight) : null,
          color: primary ? null : Colors.white.withValues(alpha: 0.05),
          border: Border.all(
            color: primary
              ? AppColors.magenta.withValues(alpha: 0.8)
              : AppColors.violet.withValues(alpha: 0.7),
            width: 1.5),
          boxShadow: primary
            ? neonGlow(AppColors.magenta, intensity: 0.6)
            : [
                BoxShadow(color: AppColors.violet.withValues(alpha: 0.35), blurRadius: 12, spreadRadius: 0),
                BoxShadow(color: AppColors.violet.withValues(alpha: 0.15), blurRadius: 24, spreadRadius: 0),
              ]),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 16,
              color: primary ? Colors.white : AppColors.t2),
          const SizedBox(width: 7),
          Text(label, style: GoogleFonts.nunito(
            fontSize: 13, fontWeight: FontWeight.w700,
            color: primary ? Colors.white : AppColors.t1)),
        ]),
      ),
    );
  }

  // ── Venue card ─────────────────────────────────────────
  Widget _venueCard(VenueModel? venue) {
    if (venue == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(children: [
          const Icon(Icons.nightlife_rounded, color: AppColors.t3, size: 22),
          const SizedBox(width: 12),
          Text('Not checked in to a venue',
            style: GoogleFonts.nunito(fontSize: 13, color: AppColors.t3)),
        ]),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          AppColors.cyan.withValues(alpha: 0.08),
          AppColors.violet.withValues(alpha: 0.06),
        ], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.7), width: 1.5),
        boxShadow: [
          BoxShadow(color: AppColors.cyan.withValues(alpha: 0.25), blurRadius: 12, spreadRadius: 0),
          BoxShadow(color: AppColors.cyan.withValues(alpha: 0.1), blurRadius: 24, spreadRadius: 0),
        ]),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            gradient: const LinearGradient(
              colors: [AppColors.cyan, AppColors.violet],
              begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: const Icon(Icons.nightlife_rounded, color: Colors.white, size: 22)),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Flexible(child: Text(venue.name,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.nunito(
                  fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.t1))),
              const SizedBox(width: 8),
              _liveBadge(),
            ]),
            const SizedBox(height: 2),
            Text('You are here · ${venue.liveCount} inside',
              style: GoogleFonts.nunito(fontSize: 11, color: AppColors.t2)),
          ],
        )),
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.cyan.withValues(alpha: 0.1),
            border: Border.all(color: AppColors.cyan.withValues(alpha: 0.3))),
          child: const Icon(Icons.location_on_rounded,
              size: 17, color: AppColors.cyan)),
      ]),
    );
  }

  Widget _liveBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: AppColors.green.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: AppColors.green.withValues(alpha: 0.5))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 5, height: 5,
        decoration: const BoxDecoration(
          shape: BoxShape.circle, color: AppColors.green)),
      const SizedBox(width: 4),
      Text('LIVE', style: GoogleFonts.nunito(
        fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.green)),
    ]));

  // ── Referral card ──────────────────────────────────────
  Widget _referralCard(String link, int weeklyPingsEarned) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: [
        AppColors.magenta.withValues(alpha: 0.10),
        AppColors.violet.withValues(alpha: 0.07),
        AppColors.cyan.withValues(alpha: 0.05),
      ], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.magenta.withValues(alpha: 0.7), width: 1.5),
      boxShadow: [
        BoxShadow(color: AppColors.magenta.withValues(alpha: 0.25), blurRadius: 12, spreadRadius: 0),
        BoxShadow(color: AppColors.magenta.withValues(alpha: 0.10), blurRadius: 24, spreadRadius: 0),
      ]),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(children: [
          Container(
            width: 28, height: 28,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.magenta, AppColors.violet])),
            child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 15)),
          const SizedBox(width: 10),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (b) => const LinearGradient(
              colors: [AppColors.cyan, AppColors.magenta]).createShader(b),
            child: Text('Refer & Earn Pings', style: GoogleFonts.nunito(
              fontSize: 13, fontWeight: FontWeight.w800,
              color: Colors.white))),
          const Spacer(),
          MicroTapScale(
            onTap: _showReferralInfo,
            child: const Icon(Icons.info_outline_rounded,
                size: 15, color: AppColors.t3)),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08))),
          child: Row(children: [
            Expanded(child: Text(link, style: GoogleFonts.nunito(
              fontSize: 12, color: AppColors.t2))),
            const SizedBox(width: 10),
            MicroTapScale(
              onTap: () {
                Clipboard.setData(ClipboardData(text: link));
                HapticFeedback.lightImpact();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('Link copied!',
                      style: GoogleFonts.nunito(color: Colors.white)),
                  backgroundColor: const Color(0xFF1A0035),
                  duration: const Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.cyan, AppColors.violet]),
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: neonGlow(AppColors.cyan, intensity: 0.28)),
                child: Text('Copy', style: GoogleFonts.nunito(
                  fontSize: 12, fontWeight: FontWeight.w700,
                  color: Colors.white))),
            ),
          ]),
        ),
        const SizedBox(height: 6),
        Text('${_weeklyMax - weeklyPingsEarned} referral pings available this week',
          style: GoogleFonts.nunito(fontSize: 10, color: AppColors.t3)),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────
//  NEON RING PAINTER — glowing dual ring around avatar
// ─────────────────────────────────────────────────────────
class _NeonRingPainter extends CustomPainter {
  final double t;
  final double avatarRadius;

  const _NeonRingPainter({required this.t, required this.avatarRadius});

  @override
  void paint(Canvas canvas, Size size) {
    final cx   = size.width / 2;
    final cy   = size.height / 2;
    // photo radius = avatarRadius + 13  (avatarD+26 / 2)
    final photoR = avatarRadius + 13;
    final rect   = Rect.fromCircle(center: Offset(cx, cy), radius: photoR);
    final angle  = t * math.pi * 2; // full rotation per loop

    final gradient = SweepGradient(
      colors: const [
        AppColors.cyan,
        Color(0xFF00FFFF),
        Color(0xFF8800FF),
        AppColors.magenta,
        Color(0xFFFF44AA),
        AppColors.cyan,
      ],
      stops: const [0.0, 0.2, 0.45, 0.65, 0.85, 1.0],
      transform: GradientRotation(angle),
    );

    // Soft outer glow
    canvas.drawCircle(
      Offset(cx, cy), photoR,
      Paint()
        ..shader = gradient.createShader(rect)
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // Thin crisp ring on top
    canvas.drawCircle(
      Offset(cx, cy), photoR,
      Paint()
        ..shader = gradient.createShader(rect)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_NeonRingPainter old) =>
      old.t != t || old.avatarRadius != avatarRadius;
}

// ─────────────────────────────────────────────────────────
//  LIGHTNING BACKGROUND PAINTER
//  Subtle flickering bolts across the full screen
// ─────────────────────────────────────────────────────────
class _LightningBgPainter extends CustomPainter {
  final double t;

  // [startXFrac, colorFrac, speedMult, phase]
  static const List<List<double>> _boltData = [
    [0.08, 0.0,  1.2, 0.0 ],
    [0.28, 0.4,  0.7, 1.6 ],
    [0.50, 0.8,  1.5, 3.0 ],
    [0.70, 0.2,  0.9, 0.9 ],
    [0.88, 1.0,  1.3, 2.2 ],
    [0.18, 0.6,  0.6, 4.1 ],
    [0.60, 0.5,  1.1, 1.1 ],
  ];

  const _LightningBgPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (var b = 0; b < _boltData.length; b++) {
      final xFrac     = _boltData[b][0];
      final colorFrac = _boltData[b][1];
      final speed     = _boltData[b][2];
      final phase     = _boltData[b][3];

      // Quadratic flash: only positive half of sine → sharp flare then darkness
      final raw   = math.sin(t * math.pi * 2 * speed + phase);
      final flash = raw > 0 ? raw * raw : 0.0;
      final alpha = flash * 0.14;
      if (alpha < 0.01) continue;

      final color = Color.lerp(AppColors.cyan, AppColors.magenta, colorFrac)!;
      final path  = _buildBolt(xFrac * size.width, size, b);

      // Wide glow pass
      paint
        ..strokeWidth = 5.0
        ..color = color.withValues(alpha: alpha * 0.18);
      canvas.drawPath(path, paint);

      // Mid glow
      paint
        ..strokeWidth = 2.5
        ..color = color.withValues(alpha: alpha * 0.55);
      canvas.drawPath(path, paint);

      // Bright core
      paint
        ..strokeWidth = 1.0
        ..color = color.withValues(alpha: alpha);
      canvas.drawPath(path, paint);

      // White hot centre on strong flashes
      if (alpha > 0.08) {
        paint
          ..strokeWidth = 0.4
          ..color = Colors.white.withValues(alpha: alpha * 0.7);
        canvas.drawPath(path, paint);
      }

      // Branch bolt from mid-point
      if (b % 2 == 0 && alpha > 0.06) {
        final branch = _buildBranch(xFrac * size.width, size, b);
        paint
          ..strokeWidth = 0.8
          ..color = color.withValues(alpha: alpha * 0.5);
        canvas.drawPath(branch, paint);
      }
    }
  }

  Path _buildBolt(double startX, Size size, int seed) {
    const segments = 6;
    final path = Path();
    path.moveTo(startX, 0);
    double x = startX;
    final segH = size.height / segments;
    for (var s = 0; s < segments; s++) {
      final jag = math.sin(t * 4.5 + seed * 2.3 + s * 1.9) * 22
                + math.sin(t * 9.1 + seed * 1.1 + s * 3.1) * 9;
      x = (x + jag).clamp(2.0, size.width - 2);
      path.lineTo(x, segH * (s + 1));
    }
    return path;
  }

  Path _buildBranch(double startX, Size size, int seed) {
    final path = Path();
    // Start from ~40% down the screen
    double x = startX + math.sin(seed * 1.7) * 15;
    final startY = size.height * 0.38;
    path.moveTo(x, startY);
    const segments = 3;
    final segH = size.height * 0.28 / segments;
    for (var s = 0; s < segments; s++) {
      final jag = math.sin(t * 5.0 + seed * 3.1 + s * 2.4) * 14;
      x = (x + jag + 12).clamp(2.0, size.width - 2); // branch angles right
      path.lineTo(x, startY + segH * (s + 1));
    }
    return path;
  }

  @override
  bool shouldRepaint(_LightningBgPainter old) => old.t != t;
}

// ─────────────────────────────────────────────────────────
//  SPOTLIGHT PAINTER — club light beams behind avatar
// ─────────────────────────────────────────────────────────
class _SpotlightPainter extends CustomPainter {
  final double t;
  const _SpotlightPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    const beamCount = 8;
    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < beamCount; i++) {
      final baseAngle = (i / beamCount) * math.pi * 2;
      final angle = baseAngle + t * math.pi * 0.15;
      final halfW = 0.04 + 0.02 * math.sin(t * math.pi * 2 + i);
      final len   = size.height * 0.7;
      final alpha = 0.025 + 0.015 * math.sin(t * math.pi * 2 + i * 1.3);

      final colorT = i / beamCount;
      paint.color = Color.lerp(AppColors.cyan, AppColors.magenta, colorT)!
          .withValues(alpha: alpha);

      final path = Path()
        ..moveTo(cx, cy)
        ..lineTo(cx + math.cos(angle - halfW) * len,
                 cy + math.sin(angle - halfW) * len)
        ..lineTo(cx + math.cos(angle + halfW) * len,
                 cy + math.sin(angle + halfW) * len)
        ..close();

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) => old.t != t;
}

// ─────────────────────────────────────────────────────────
//  EDIT PROFILE PAGE
// ─────────────────────────────────────────────────────────
const _kOrientations = [
  'Straight', 'Gay', 'Lesbian', 'Bisexual',
  'Pansexual', 'Asexual', 'Queer', 'Fluid', 'Not sure yet',
];

class _EditProfilePage extends StatefulWidget {
  final String initialName, initialBio;
  final Set<String> initialTags;
  final File? initialPhoto;
  final String initialGender;
  final bool initialShowGender;
  final String initialOrientation;
  final bool initialShowOrientation;
  final void Function(
    String, String, Set<String>, File?, String, bool, String, bool) onSave;

  const _EditProfilePage({
    required this.initialName, required this.initialBio,
    required this.initialTags, required this.initialPhoto,
    required this.initialGender, required this.initialShowGender,
    required this.initialOrientation, required this.initialShowOrientation,
    required this.onSave});

  @override State<_EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<_EditProfilePage> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _bioCtrl;
  late final Set<String> _tags;
  File? _photo;
  late String _gender;
  late bool _showGender;
  late String _orientation;
  late bool _showOrientation;

  @override
  void initState() {
    super.initState();
    _nameCtrl      = TextEditingController(text: widget.initialName);
    _bioCtrl       = TextEditingController(text: widget.initialBio);
    _tags          = Set.from(widget.initialTags);
    _photo         = widget.initialPhoto;
    _gender        = widget.initialGender;
    _showGender    = widget.initialShowGender;
    _orientation   = widget.initialOrientation;
    _showOrientation = widget.initialShowOrientation;
  }

  @override
  void dispose() { _nameCtrl.dispose(); _bioCtrl.dispose(); super.dispose(); }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null || !mounted) return;
    final dir  = await getApplicationDocumentsDirectory();
    final dest = '${dir.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final saved = await File(picked.path).copy(dest);
    if (!mounted) return;
    setState(() => _photo = saved);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
            child: Row(children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: AppColors.t2, size: 20)),
              Expanded(child: Text('Edit Profile',
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(fontSize: 18,
                    fontWeight: FontWeight.w700, color: AppColors.t1))),
              const SizedBox(width: 44),
            ]),
          ),
          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Center(child: GestureDetector(
                onTap: _pickPhoto,
                child: Stack(alignment: Alignment.center, children: [
                  Container(width: 110, height: 110,
                    decoration: const BoxDecoration(shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [AppColors.cyan, AppColors.magenta, AppColors.violet],
                        begin: Alignment.topLeft, end: Alignment.bottomRight)),
                    padding: const EdgeInsets.all(2.5),
                    child: ClipOval(child: _photo != null
                        ? Image.file(_photo!, fit: BoxFit.cover)
                        : Container(color: const Color(0xFF0A0025),
                            child: Center(child: Text(
                              _nameCtrl.text.isNotEmpty ? _nameCtrl.text[0].toUpperCase() : '?',
                              style: GoogleFonts.nunito(
                                fontSize: 48, fontWeight: FontWeight.w800,
                                foreground: Paint()..shader = const LinearGradient(
                                  colors: [AppColors.cyan, AppColors.magenta],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight)
                                .createShader(const Rect.fromLTWH(0,0,56,56)))))))),
                  Positioned(right: 0, bottom: 0,
                    child: Container(width: 30, height: 30,
                      decoration: BoxDecoration(shape: BoxShape.circle,
                        gradient: const LinearGradient(
                            colors: [AppColors.magenta, AppColors.violet]),
                        boxShadow: neonGlow(AppColors.magenta, intensity: 0.5),
                        border: Border.all(color: AppColors.bg, width: 2)),
                      child: const Icon(Icons.camera_alt_rounded,
                          color: Colors.white, size: 14))),
                ]),
              )),
              const SizedBox(height: 6),
              Center(child: Text('Tap to change photo',
                style: GoogleFonts.nunito(fontSize: 11, color: AppColors.t3))),
              const SizedBox(height: 22),
              _label('DISPLAY NAME'), const SizedBox(height: 6), _field(_nameCtrl),
              const SizedBox(height: 16),
              _label('BIO'), const SizedBox(height: 6),
              _field(_bioCtrl, maxLines: 3,
                  hint: 'Tell people what brings you here tonight...'),
              const SizedBox(height: 20),
              Row(children: [
                _label('VIBE TAGS'), const Spacer(),
                Text('${_tags.length}/3', style: GoogleFonts.nunito(
                    fontSize: 12, color: AppColors.t3)),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8,
                children: kPersonalityTags.take(15).map((t) {
                  final sel = _tags.contains(t);
                  final dis = !sel && _tags.length >= 3;
                  return Opacity(opacity: dis ? 0.35 : 1.0,
                    child: TagChip(label: t, selected: sel,
                      color: sel ? AppColors.magenta : null,
                      onTap: dis ? null : () => setState(() =>
                          sel ? _tags.remove(t) : _tags.add(t))));
                }).toList()),
              const SizedBox(height: 28),
              _label('GENDER'),
              const SizedBox(height: 10),
              Row(children: [
                for (final g in ['Man', 'Woman', 'Beyond Binary']) ...[
                  Expanded(child: _genderTile(g)),
                  if (g != 'Beyond Binary') const SizedBox(width: 8),
                ],
              ]),
              const SizedBox(height: 10),
              _cpCheckbox(
                'Show gender on profile',
                _showGender,
                (v) => setState(() => _showGender = v),
              ),
              const SizedBox(height: 24),
              _label('SEXUALITY'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kOrientations.map((o) {
                  final sel = _orientation == o;
                  return TagChip(
                    label: o,
                    selected: sel,
                    color: sel ? AppColors.cyan : null,
                    onTap: () => setState(
                        () => _orientation = sel ? '' : o),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              _cpCheckbox(
                'Show sexuality on profile',
                _showOrientation,
                (v) => setState(() => _showOrientation = v),
              ),
              const SizedBox(height: 30),
              GradientButton(label: 'Save Changes', height: 52,
                onPressed: () {
                  widget.onSave(
                    _nameCtrl.text.trim(), _bioCtrl.text.trim(),
                    Set.from(_tags), _photo,
                    _gender, _showGender,
                    _orientation, _showOrientation,
                  );
                  Navigator.pop(context);
                }),
            ]),
          )),
        ])),
      ),
    );
  }

  Widget _label(String t) => Text(t, style: GoogleFonts.nunito(
      fontSize: 10, fontWeight: FontWeight.w700,
      color: AppColors.t3, letterSpacing: 1.2));

  Widget _genderTile(String value) {
    final sel = _gender == value;
    return GestureDetector(
      onTap: () => setState(() => _gender = sel ? '' : value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          color: sel
              ? AppColors.cyan.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: sel
                ? AppColors.cyan.withValues(alpha: 0.75)
                : Colors.white.withValues(alpha: 0.08),
            width: sel ? 1.5 : 1,
          ),
          boxShadow: sel ? neonGlow(AppColors.cyan, intensity: 0.25) : null,
        ),
        child: Center(
          child: Text(value,
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: sel ? AppColors.cyan : AppColors.t2,
              )),
        ),
      ),
    );
  }

  Widget _cpCheckbox(String label, bool value, ValueChanged<bool> onChanged) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: Row(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 20, height: 20,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            color: value
                ? AppColors.cyan.withValues(alpha: 0.2)
                : Colors.white.withValues(alpha: 0.05),
            border: Border.all(
              color: value
                  ? AppColors.cyan
                  : Colors.white.withValues(alpha: 0.2),
              width: 1.5,
            ),
          ),
          child: value
              ? const Icon(Icons.check_rounded,
                  color: AppColors.cyan, size: 13)
              : null,
        ),
        const SizedBox(width: 10),
        Text(label,
            style: GoogleFonts.nunito(
              fontSize: 13,
              color: AppColors.t2,
              fontWeight: FontWeight.w500,
            )),
      ]),
    );
  }

  Widget _field(TextEditingController c, {int maxLines = 1, String? hint}) =>
    TextField(controller: c, maxLines: maxLines,
      style: GoogleFonts.nunito(fontSize: 14, color: AppColors.t1),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.nunito(fontSize: 13, color: AppColors.t3),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(color: AppColors.cyan.withValues(alpha: 0.3))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: AppColors.cyan, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 12)));
}
