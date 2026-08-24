import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'blocked_users_screen.dart';
import 'data_privacy_screen.dart';
import 'splash_screen.dart';

// ─────────────────────────────────────────────────────────
//  SETTINGS SCREEN — app preferences with toggle animations
// ─────────────────────────────────────────────────────────
class SettingsScreen extends StatefulWidget {
  final String mode;
  final VoidCallback? onOpenStore;
  final bool initialShowOnRadar;
  final ValueChanged<bool>? onRadarChanged;
  const SettingsScreen({
    super.key,
    this.mode = 'vibes',
    this.onOpenStore,
    this.initialShowOnRadar = true,
    this.onRadarChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Notification prefs
  bool _notifMatches  = true;
  bool _notifMessages = true;
  bool _notifNearby   = false;

  // Privacy prefs
  late bool _showOnRadar;
  bool _showLastSeen = false;

  @override
  void initState() {
    super.initState();
    _showOnRadar = widget.initialShowOnRadar;
  }

  // Discovery prefs
  RangeValues _ageRange = const RangeValues(21, 35);
  final Set<String> _showMe = {'Everyone'};

  bool get _isHeat => widget.mode == 'heat';

  // Heat palette helpers
  static const _heatAccent  = Color(0xFFFF3A1A);
  static const _heatCard    = Color(0xFF3D0018);
  static const _heatBorder  = Color(0xFFCC0044);

  void _logout() {
    FirebaseAuth.instance.signOut(); // best-effort; don't await to keep UI responsive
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

  Future<void> _onRadarToggle(bool newValue) async {
    if (newValue) {
      setState(() => _showOnRadar = true);
      widget.onRadarChanged?.call(true);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _isHeat ? const Color(0xFF3D0018) : AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Turn off radar?',
            style: GoogleFonts.nunito(
                color: AppColors.t1,
                fontSize: 18,
                fontWeight: FontWeight.w700)),
        content: Text(
          'Other users won\'t be able to discover you in the Discover tab. '
          'You also won\'t see other users there unless you turn this back on.\n\n'
          'Any active Ping sessions you already have will continue as normal.',
          style: GoogleFonts.nunito(
              color: AppColors.t2, fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Keep on',
                style: GoogleFonts.nunito(
                    color: AppColors.t3, fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Turn off',
                style: GoogleFonts.nunito(
                    color: AppColors.nope, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      setState(() => _showOnRadar = false);
      widget.onRadarChanged?.call(false);
    }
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
                    style: GoogleFonts.nunito(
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
              _Toggle('New matches',   'When someone pings you back', _notifMatches,  (v) => setState(() => _notifMatches  = v), accent: accent),
              _Toggle('New messages',  'Chat notifications',          _notifMessages, (v) => setState(() => _notifMessages = v), accent: accent),
              _Toggle('Nearby alerts', 'People matching your type',   _notifNearby,   (v) => setState(() => _notifNearby   = v), accent: accent),
            ],
          ),

          // ── Privacy
          _Section(
            title: 'Privacy',
            isHeat: isHeat,
            children: [
              _Toggle('Show on radar',  'Appear in Discover & on the venue map', _showOnRadar,  _onRadarToggle,                                   accent: accent),
              _Toggle('Last seen',      'Show when you were active',              _showLastSeen, (v) => setState(() => _showLastSeen = v), accent: accent),
            ],
          ),

          // ── Discovery
          _Section(
            title: 'Discovery',
            isHeat: isHeat,
            children: [
              GestureDetector(
                onTap: () async {
                  final result = await Navigator.push<Set<String>>(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (_, a, __) =>
                          _DatePreferencesPage(selected: Set.from(_showMe)),
                      transitionsBuilder: (_, a, __, child) => SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(1, 0), end: Offset.zero,
                        ).animate(CurvedAnimation(
                            parent: a, curve: Curves.easeOutCubic)),
                        child: child),
                      transitionDuration: const Duration(milliseconds: 320),
                    ),
                  );
                  if (result != null) setState(() { _showMe..clear()..addAll(result); });
                },
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  child: Row(children: [
                    Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(Icons.favorite_outline_rounded, size: 17, color: accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Date preferences',
                            style: GoogleFonts.nunito(
                                fontSize: 14, fontWeight: FontWeight.w600,
                                color: AppColors.t1)),
                        Text(_showMe.join(', '),
                            style: GoogleFonts.nunito(
                                fontSize: 12, color: AppColors.t3)),
                      ],
                    )),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.t3, size: 18),
                  ]),
                ),
              ),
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
              _ActionTile('Ping Store',     Icons.bolt_rounded,           AppColors.cyan,  widget.onOpenStore ?? () {}),
              _ActionTile('Blocked users',  Icons.block_rounded,          AppColors.t3,
                  () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const BlockedUsersScreen()))),
              _ActionTile('Data & privacy', Icons.shield_outlined,        AppColors.t3,
                  () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => DataPrivacyScreen(isHeat: isHeat)))),
              _ActionTile('Delete account', Icons.delete_outline_rounded, AppColors.nope,  _showDeleteAccountDialog),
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
                style: GoogleFonts.nunito(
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
                style: GoogleFonts.nunito(
                    fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.t1)),
            Text(sub,
                style: GoogleFonts.nunito(fontSize: 12, color: AppColors.t3)),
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

// ── Date Preferences Page ────────────────────────────────────
class _DatePreferencesPage extends StatefulWidget {
  final Set<String> selected;
  const _DatePreferencesPage({required this.selected});

  @override
  State<_DatePreferencesPage> createState() => _DatePreferencesPageState();
}

class _DatePreferencesPageState extends State<_DatePreferencesPage> {
  late final Set<String> _selected;

  static const _options = <_PrefOption>[
    _PrefOption('Men',          Icons.male_rounded,        'Show men on your Discover tab'),
    _PrefOption('Women',        Icons.female_rounded,      'Show women on your Discover tab'),
    _PrefOption('Beyond Binary', Icons.transgender_rounded, 'Show non-binary and gender-diverse people'),
    _PrefOption('Everyone',     Icons.people_alt_rounded,  'Show everyone regardless of gender'),
  ];

  @override
  void initState() {
    super.initState();
    _selected = Set.from(widget.selected);
  }

  void _toggle(String option) {
    setState(() {
      if (option == 'Everyone') {
        _selected..clear()..add('Everyone');
      } else {
        _selected.remove('Everyone');
        if (_selected.contains(option)) {
          if (_selected.length > 1) _selected.remove(option);
        } else {
          _selected.add(option);
        }
        // Auto-select Everyone when all three specific options are chosen
        const specific = {'Men', 'Women', 'Beyond Binary'};
        if (specific.every(_selected.contains)) {
          _selected..clear()..add('Everyone');
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      showFullScene: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
              child: Row(children: [
                IconButton(
                  onPressed: () => Navigator.pop(context, _selected),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: AppColors.t2, size: 20)),
                Expanded(child: Text('Date Preferences',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(fontSize: 18,
                      fontWeight: FontWeight.w700, color: AppColors.t1))),
                const SizedBox(width: 44),
              ]),
            ),
            Expanded(child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 40),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Who do you want to see?',
                  style: GoogleFonts.nunito(
                    fontSize: 22, fontWeight: FontWeight.w800,
                    color: AppColors.t1,
                    shadows: neonTextGlow(AppColors.cyan, intensity: 0.2))),
                const SizedBox(height: 8),
                Text('Choose who shows up on your Discover tab. You can select more than one.',
                  style: GoogleFonts.nunito(
                    fontSize: 14, color: AppColors.t2, height: 1.55)),
                const SizedBox(height: 32),
                for (final opt in _options) ...[
                  _optionTile(opt),
                  const SizedBox(height: 12),
                ],
              ]),
            )),
          ]),
        ),
      ),
    );
  }

  Widget _optionTile(_PrefOption opt) {
    final sel = _selected.contains(opt.label);
    return GestureDetector(
      onTap: () => _toggle(opt.label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: sel
              ? AppColors.cyan.withValues(alpha: 0.10)
              : Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: sel
                ? AppColors.cyan.withValues(alpha: 0.75)
                : Colors.white.withValues(alpha: 0.07),
            width: sel ? 1.5 : 1,
          ),
          boxShadow: sel ? neonGlow(AppColors.cyan, intensity: 0.22) : null,
        ),
        child: Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              color: sel
                  ? AppColors.cyan.withValues(alpha: 0.18)
                  : Colors.white.withValues(alpha: 0.06),
            ),
            child: Icon(opt.icon, size: 22,
                color: sel ? AppColors.cyan : AppColors.t3)),
          const SizedBox(width: 16),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(opt.label,
                  style: GoogleFonts.nunito(
                    fontSize: 15, fontWeight: FontWeight.w700,
                    color: sel ? AppColors.cyan : AppColors.t1)),
              const SizedBox(height: 2),
              Text(opt.description,
                  style: GoogleFonts.nunito(
                    fontSize: 13, color: AppColors.t3, height: 1.4)),
            ],
          )),
          const SizedBox(width: 12),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 22, height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: sel
                  ? AppColors.cyan.withValues(alpha: 0.2)
                  : Colors.transparent,
              border: Border.all(
                color: sel ? AppColors.cyan : AppColors.t3,
                width: 1.5,
              ),
            ),
            child: sel
                ? const Icon(Icons.check_rounded,
                    color: AppColors.cyan, size: 13)
                : null,
          ),
        ]),
      ),
    );
  }
}

class _PrefOption {
  final String label, description;
  final IconData icon;
  const _PrefOption(this.label, this.icon, this.description);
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
              style: GoogleFonts.nunito(
                  fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.t1)),
          const Spacer(),
          Text(display,
              style: GoogleFonts.nunito(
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
              style: GoogleFonts.nunito(
                  fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.t1)),
          const Spacer(),
          Text(display,
              style: GoogleFonts.nunito(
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
              style: GoogleFonts.nunito(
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
    // TODO: call backend — e.g. await AuthService.deleteAccount();
    // This will remove the user record, profile, messages, and all associated
    // data from the database. On success, navigate to splash.
    await Future.delayed(const Duration(milliseconds: 800)); // replace with real call
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onDeleted();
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
            style: GoogleFonts.nunito(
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
            style: GoogleFonts.nunito(
                color: AppColors.t2, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 16),
          Text('Type CONFIRM to proceed:',
              style: GoogleFonts.nunito(
                  color: AppColors.t3,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _ctrl,
            autofocus: true,
            style: GoogleFonts.nunito(color: AppColors.t1, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'CONFIRM',
              hintStyle: GoogleFonts.nunito(color: AppColors.t3, fontSize: 15),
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
              style: GoogleFonts.nunito(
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
                  style: GoogleFonts.nunito(
                      color: _canDelete ? AppColors.nope : AppColors.t3,
                      fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

