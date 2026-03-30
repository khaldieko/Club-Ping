import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'splash_screen.dart';
import 'ping_store_screen.dart';

// ─────────────────────────────────────────────────────────
//  SETTINGS SCREEN — app preferences with toggle animations
// ─────────────────────────────────────────────────────────
class SettingsScreen extends StatefulWidget {
  final String mode;
  const SettingsScreen({super.key, this.mode = 'vibes'});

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
  bool _showOnRadar   = true;
  bool _showLastSeen  = false;
  bool _incognitoMode = false;

  // Discovery prefs
  RangeValues _ageRange  = const RangeValues(21, 35);

  final bool _isPro = false; // set true when user has Club Ping Pro

  bool get _isHeat => widget.mode == 'heat';

  // Heat palette helpers
  static const _heatAccent  = Color(0xFFFF3A1A);
  static const _heatCard    = Color(0xFF3D0018);
  static const _heatBorder  = Color(0xFFCC0044);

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

  Future<void> _showDeleteAccountDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteAccountDialog(
        isHeat: _isHeat,
        onDeleted: _navigateToSplash,
      ),
    );
  }

  void _navigateToSplash() {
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
    final isHeat = _isHeat;
    final accent  = isHeat ? _heatAccent  : AppColors.primary;

    Widget body = Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(slivers: [
          // ── Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
              child: Row(children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: isHeat ? _heatCard : AppColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: isHeat
                              ? _heatBorder.withValues(alpha: 0.5)
                              : AppColors.border2),
                    ),
                    child: Icon(Icons.arrow_back_ios_new_rounded,
                        size: 16,
                        color: isHeat ? _heatAccent : AppColors.t2),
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
          _Section(
            title: 'Notifications',
            isHeat: isHeat,
            children: [
              _Toggle('New matches',   'When someone pings you back',   _notifMatches,  (v) => setState(() => _notifMatches  = v), accent: accent),
              _Toggle('New messages',  'Chat notifications',             _notifMessages, (v) => setState(() => _notifMessages = v), accent: accent),
              _Toggle('Nearby alerts', 'People matching your type',      _notifNearby,   (v) => setState(() => _notifNearby   = v), accent: accent),
              _Toggle('Vibe updates',  'Changes to your matches',        _notifVibe,     (v) => setState(() => _notifVibe     = v), accent: accent),
            ],
          ),

          // ── Privacy
          _Section(
            title: 'Privacy',
            isHeat: isHeat,
            children: [
              _Toggle('Show on radar',  'Appear on the venue map',   _showOnRadar,   (v) => setState(() => _showOnRadar   = v), accent: accent),
              _Toggle('Last seen',      'Show when you were active', _showLastSeen,  (v) => setState(() => _showLastSeen  = v), accent: accent),
              _ProLockedToggle(
                label: 'Incognito mode',
                subtitle: 'Browse without being seen',
                value: _incognitoMode,
                isPro: _isPro,
                accent: _incognitoMode ? AppColors.secondary : accent,
                onChanged: (v) => setState(() => _incognitoMode = v),
                onProTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const PingStoreScreen())),
              ),
            ],
          ),

          // ── Discovery
          _Section(
            title: 'Discovery',
            isHeat: isHeat,
            children: [
              _RangeTile(
                label: 'Age range',
                range: _ageRange,
                min: 18, max: 60,
                display: '${_ageRange.start.round()} – ${_ageRange.end.round()}',
                accent: accent,
                onChanged: (v) => setState(() => _ageRange = v),
              ),
            ],
          ),

          // ── Account
          _Section(
            title: 'Account',
            isHeat: isHeat,
            children: [
              _ActionTile('Edit profile',   Icons.edit_rounded,           accent,           () {}),
              _ActionTile('Blocked users',  Icons.block_rounded,          AppColors.t3,     () {}),
              _ActionTile('Data & privacy', Icons.shield_outlined,        AppColors.t3,     () {}),
              _ActionTile('Delete account', Icons.delete_outline_rounded, AppColors.nope,   _showDeleteAccountDialog),
            ],
          ),

          // ── Log out
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
              child: CardEntranceAnimation(
                child: _HeatableCard(
                  isHeat: isHeat,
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
    );

    if (isHeat) {
      return Stack(children: [
        // Heat atmosphere background
        Container(
          decoration: const BoxDecoration(color: Color(0xFF120002)),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topCenter,
                radius: 1.2,
                colors: [
                  const Color(0xFFBB0A00).withValues(alpha: 0.35),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        body,
      ]);
    }

    return AnimatedClubBackground(
      showFullScene: false,
      child: body,
    );
  }
}

// ── Heat-aware card ─────────────────────────────────────────
class _HeatableCard extends StatelessWidget {
  final Widget child;
  final bool isHeat;
  final EdgeInsetsGeometry? padding;

  const _HeatableCard({
    required this.child,
    required this.isHeat,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    if (!isHeat) {
      return GlassCard(padding: padding, child: child);
    }
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF3D0018),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFFCC0044).withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFFAA0035).withValues(alpha: 0.3),
              blurRadius: 18,
              spreadRadius: 1),
        ],
      ),
      child: child,
    );
  }
}

// ── Section wrapper ────────────────────────────────────────
class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final bool isHeat;
  const _Section({required this.title, required this.children, this.isHeat = false});

  @override
  Widget build(BuildContext context) {
    final titleColor = isHeat
        ? const Color(0xFFCC0044).withValues(alpha: 0.9)
        : AppColors.t3;
    final divColor = isHeat
        ? const Color(0xFFCC0044).withValues(alpha: 0.25)
        : AppColors.border;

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
                    color: titleColor,
                    letterSpacing: 1.4)),
          ),
          CardEntranceAnimation(
            child: _HeatableCard(
              isHeat: isHeat,
              padding: EdgeInsets.zero,
              child: Column(
                children: children.asMap().entries.map((e) {
                  final isLast = e.key == children.length - 1;
                  return Column(children: [
                    e.value,
                    if (!isLast)
                      Divider(height: 1, indent: 16, endIndent: 0, color: divColor),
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
  final Color accent;
  const _Toggle(this.label, this.sub, this.value, this.onChanged, {this.accent = AppColors.primary});

  @override
  Widget build(BuildContext context) {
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
              color: value ? accent : AppColors.cardHigh,
              boxShadow: value ? neonGlow(accent, intensity: 0.4) : null,
              border: Border.all(
                  color: value ? accent.withValues(alpha: 0.6) : AppColors.border),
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
  final Color accent;
  final ValueChanged<double> onChanged;
  const _SliderTile({
    required this.label, required this.value,
    required this.min,   required this.max,
    required this.display, required this.onChanged,
    required this.accent,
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
                  fontSize: 13, fontWeight: FontWeight.w600, color: accent)),
        ]),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: accent,
            inactiveTrackColor: AppColors.border,
            thumbColor: Colors.white,
            overlayColor: accent.withValues(alpha: 0.15),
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
  final Color accent;
  final ValueChanged<RangeValues> onChanged;
  const _RangeTile({
    required this.label,   required this.range,
    required this.min,     required this.max,
    required this.display, required this.onChanged,
    this.accent = AppColors.primary,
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
                  fontSize: 13, fontWeight: FontWeight.w600, color: accent)),
        ]),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: accent,
            inactiveTrackColor: AppColors.border,
            thumbColor: Colors.white,
            overlayColor: accent.withValues(alpha: 0.15),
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
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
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
          const Icon(Icons.chevron_right_rounded, color: AppColors.t3, size: 18),
        ]),
      ),
    );
  }
}

// ── Delete account dialog ──────────────────────────────────
class _DeleteAccountDialog extends StatefulWidget {
  final bool isHeat;
  final VoidCallback onDeleted;
  const _DeleteAccountDialog({required this.isHeat, required this.onDeleted});

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _ctrl = TextEditingController();
  bool _deleting = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  bool get _canDelete => _ctrl.text.trim() == 'CONFIRM' && !_deleting;

  Future<void> _delete() async {
    setState(() => _deleting = true);

    final user = FirebaseAuth.instance.currentUser;
    final uid  = user?.uid;

    // Delete Firestore doc (best effort)
    if (uid != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).delete();
      } catch (_) {}
    }

    // Delete Auth user; fall back to sign-out if recent-login required
    try {
      await user?.delete();
    } catch (_) {
      try { await FirebaseAuth.instance.signOut(); } catch (_) {}
    }

    if (!mounted) return;
    Navigator.of(context).pop();   // close dialog
    widget.onDeleted();            // navigate to splash
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.isHeat ? const Color(0xFF3D0018) : AppColors.card;

    return AlertDialog(
      backgroundColor: bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: AppColors.nope.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.delete_forever_rounded,
              color: AppColors.nope, size: 20),
        ),
        const SizedBox(width: 12),
        Text('Delete Account',
            style: GoogleFonts.outfit(
                color: AppColors.t1,
                fontSize: 18,
                fontWeight: FontWeight.w700)),
      ]),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This will permanently delete your account and all your data. This cannot be undone.',
            style: GoogleFonts.dmSans(
                color: AppColors.t2, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 16),
          Text('Type CONFIRM to proceed:',
              style: GoogleFonts.dmSans(
                  color: AppColors.t3,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _ctrl,
            autofocus: true,
            style: GoogleFonts.dmSans(color: AppColors.t1, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'CONFIRM',
              hintStyle: GoogleFonts.dmSans(color: AppColors.t3, fontSize: 15),
              filled: true,
              fillColor: AppColors.cardHigh,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.nope, width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.of(context).pop(),
          child: Text('Cancel',
              style: GoogleFonts.dmSans(
                  color: AppColors.t3, fontWeight: FontWeight.w600)),
        ),
        TextButton(
          onPressed: _canDelete ? _delete : null,
          child: _deleting
              ? const SizedBox(
                  width: 16, height: 16,
                  child: CircularProgressIndicator(
                      color: AppColors.nope, strokeWidth: 2))
              : Text('Delete',
                  style: GoogleFonts.dmSans(
                      color: _canDelete ? AppColors.nope : AppColors.t3,
                      fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

// ── Pro-locked toggle ──────────────────────────────────────
class _ProLockedToggle extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool value;
  final bool isPro;
  final Color accent;
  final ValueChanged<bool> onChanged;
  final VoidCallback onProTap;

  const _ProLockedToggle({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.isPro,
    required this.accent,
    required this.onChanged,
    required this.onProTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isPro ? null : onProTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(label,
                      style: GoogleFonts.dmSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.t1)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [Color(0xFFFFB700), Color(0xFFFF8C00)]),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('PRO',
                        style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5)),
                  ),
                ]),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: GoogleFonts.dmSans(
                        fontSize: 12, color: AppColors.t3)),
              ],
            ),
          ),
          if (!isPro)
            const Icon(Icons.lock_rounded, color: AppColors.t3, size: 18)
          else
            _ToggleSwitch(value: value, accent: accent, onChanged: onChanged),
        ]),
      ),
    );
  }
}

// minimal inline toggle used by _ProLockedToggle
class _ToggleSwitch extends StatelessWidget {
  final bool value;
  final Color accent;
  final ValueChanged<bool> onChanged;
  const _ToggleSwitch(
      {required this.value,
      required this.accent,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: 46, height: 26,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          color: value ? accent : AppColors.cardHigh,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20, height: 20,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
