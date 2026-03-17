import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'splash_screen.dart';

// ─────────────────────────────────────────────────────────
//  SETTINGS SCREEN — app preferences with toggle animations
// ─────────────────────────────────────────────────────────
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Notification prefs
  bool _notifMatches  = true;
  bool _notifMessages = true;
  bool _notifNearby   = false;
  bool _notifVibe     = true;

  // Privacy prefs
  bool _showDistance  = true;
  bool _showOnRadar   = true;
  bool _showLastSeen  = false;
  bool _incognitoMode = false;

  // Discovery prefs
  double _distanceRadius = 50;
  RangeValues _ageRange  = const RangeValues(21, 35);

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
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

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      showFullScene: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(slivers: [
            // ── Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
                child: Row(children: [
                  MicroTapScale(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border2),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded,
                          size: 16, color: AppColors.t2),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text('Settings',
                      style: GoogleFonts.outfit(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.t1)),
                ]),
              ),
            ),

            // ── Notifications
            _Section(title: 'Notifications', children: [
              _Toggle('New matches',   'When someone pings you back',   _notifMatches,  (v) => setState(() => _notifMatches  = v)),
              _Toggle('New messages',  'Chat notifications',             _notifMessages, (v) => setState(() => _notifMessages = v)),
              _Toggle('Nearby alerts', 'People matching your type',      _notifNearby,   (v) => setState(() => _notifNearby   = v)),
              _Toggle('Vibe updates',  'Changes to your matches',        _notifVibe,     (v) => setState(() => _notifVibe     = v)),
            ]),

            // ── Privacy
            _Section(title: 'Privacy', children: [
              _Toggle('Show distance',  'How far away you appear',   _showDistance,  (v) => setState(() => _showDistance  = v)),
              _Toggle('Show on radar',  'Appear on the venue map',   _showOnRadar,   (v) => setState(() => _showOnRadar   = v)),
              _Toggle('Last seen',      'Show when you were active', _showLastSeen,  (v) => setState(() => _showLastSeen  = v)),
              _Toggle('Incognito mode', 'Browse without being seen', _incognitoMode, (v) => setState(() => _incognitoMode = v),
                  color: _incognitoMode ? AppColors.secondary : null),
            ]),

            // ── Discovery
            _Section(title: 'Discovery', children: [
              _SliderTile(
                label: 'Distance radius',
                value: _distanceRadius,
                min: 5, max: 100,
                display: '${_distanceRadius.round()}m',
                onChanged: (v) => setState(() => _distanceRadius = v),
              ),
              _RangeTile(
                label: 'Age range',
                range: _ageRange,
                min: 18, max: 60,
                display: '${_ageRange.start.round()} – ${_ageRange.end.round()}',
                onChanged: (v) => setState(() => _ageRange = v),
              ),
            ]),

            // ── Account
            _Section(title: 'Account', children: [
              _ActionTile('Edit profile',   Icons.edit_rounded,           AppColors.primary, () {}),
              _ActionTile('Blocked users',  Icons.block_rounded,          AppColors.t3,      () {}),
              _ActionTile('Data & privacy', Icons.shield_outlined,        AppColors.t3,      () {}),
              _ActionTile('Delete account', Icons.delete_outline_rounded, AppColors.nope,    () {}),
            ]),

            // ── Log out
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
                child: CardEntranceAnimation(
                  child: GlassCard(
                    padding: EdgeInsets.zero,
                    child: _ActionTile(
                      'Log out',
                      Icons.logout_rounded,
                      AppColors.nope,
                      _logout,
                    ),
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ]),
        ),
      ),
    );
  }
}

// ── Section wrapper ────────────────────────────────────────
class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(title.toUpperCase(),
                style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.t3,
                    letterSpacing: 1.4)),
          ),
          CardEntranceAnimation(
            child: GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: children.asMap().entries.map((e) {
                  final isLast = e.key == children.length - 1;
                  return Column(children: [
                    e.value,
                    if (!isLast)
                      const Divider(height: 1, indent: 16, endIndent: 0),
                  ]);
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}

// ── Toggle row ─────────────────────────────────────────────
class _Toggle extends StatelessWidget {
  final String label, sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? color;
  const _Toggle(this.label, this.sub, this.value, this.onChanged, {this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.t1)),
            Text(sub,
                style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.t3)),
          ]),
        ),
        GestureDetector(
          onTap: () => onChanged(!value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 46, height: 26,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              color: value ? c : AppColors.cardHigh,
              boxShadow: value ? neonGlow(c, intensity: 0.4) : null,
              border: Border.all(
                  color: value ? c.withValues(alpha: 0.6) : AppColors.border),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 20, height: 20,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 4)
                  ],
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ── Slider row ─────────────────────────────────────────────
class _SliderTile extends StatelessWidget {
  final String label, display;
  final double value, min, max;
  final ValueChanged<double> onChanged;
  const _SliderTile({
    required this.label, required this.value,
    required this.min,   required this.max,
    required this.display, required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(label,
              style: GoogleFonts.outfit(
                  fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.t1)),
          const Spacer(),
          Text(display,
              style: GoogleFonts.dmSans(
                  fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
        ]),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.border,
            thumbColor: Colors.white,
            overlayColor: AppColors.primary.withValues(alpha: 0.15),
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
          ),
          child: Slider(value: value, min: min, max: max, onChanged: onChanged),
        ),
      ]),
    );
  }
}

// ── Range slider row ───────────────────────────────────────
class _RangeTile extends StatelessWidget {
  final String label, display;
  final RangeValues range;
  final double min, max;
  final ValueChanged<RangeValues> onChanged;
  const _RangeTile({
    required this.label,   required this.range,
    required this.min,     required this.max,
    required this.display, required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(label,
              style: GoogleFonts.outfit(
                  fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.t1)),
          const Spacer(),
          Text(display,
              style: GoogleFonts.dmSans(
                  fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
        ]),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.border,
            thumbColor: Colors.white,
            overlayColor: AppColors.primary.withValues(alpha: 0.15),
            trackHeight: 3,
            rangeThumbShape: const RoundRangeSliderThumbShape(enabledThumbRadius: 8),
          ),
          child: RangeSlider(
            values: range, min: min, max: max, onChanged: onChanged),
        ),
      ]),
    );
  }
}

// ── Action tile ────────────────────────────────────────────
class _ActionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActionTile(this.label, this.icon, this.color, this.onTap);

  @override
  Widget build(BuildContext context) {
    return MicroTapScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 12),
          Text(label,
              style: GoogleFonts.outfit(
                  fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.t1)),
          const Spacer(),
          Icon(Icons.chevron_right_rounded, color: AppColors.t3, size: 18),
        ]),
      ),
    );
  }
}
