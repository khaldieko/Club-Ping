import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'discover_screen.dart';
import 'ping_screen.dart';
import 'ping_store_screen.dart';
import 'profile_screen.dart';

// ─────────────────────────────────────────────────────────
//  MAIN SHELL v5
//  Session state lives here so it survives tab switches
// ─────────────────────────────────────────────────────────
class MainShell extends StatefulWidget {
  /// Extra pings added on top of the base 10 (e.g. referral bonus).
  final int bonusPings;
  const MainShell({super.key, this.bonusPings = 0});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _idx = 0, _prev = 0;
  late int _pingCount;

  // ── Session state (persists across tab switches) ────────
  Match?         _activeMatch;
  DateTime?      _sessionEnd;
  Duration       _remaining = const Duration(minutes: 20);
  Timer?         _countdown;
  Timer?         _refillTimer;
  List<Message>  _chatMessages = [];
  Venue?         _selectedVenue;

  // ── Radar / discoverability ──────────────────────────────
  bool _showOnRadar = true;

  @override
  void initState() {
    super.initState();
    _pingCount = 10 + widget.bonusPings;
    _startRefillTimer();
  }

  // ── Refill: top up to 10 every 6 h if below 10 ─────────
  void _startRefillTimer() {
    _refillTimer = Timer.periodic(const Duration(hours: 6), (_) {
      if (!mounted) return;
      if (_pingCount < 10) setState(() => _pingCount = 10);
    });
  }

  // ── Session management ──────────────────────────────────
  void _activateSession(Match match) {
    _countdown?.cancel();
    final end = DateTime.now().add(const Duration(minutes: 20));
    setState(() {
      _activeMatch  = match;
      _sessionEnd   = end;
      _remaining    = const Duration(minutes: 20);
      _chatMessages = List.from(match.messages);
      _idx          = 1; // switch to Pings tab
      _prev         = 0;
    });
    _startCountdown();
  }

  void _startCountdown() {
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final rem = _sessionEnd!.difference(DateTime.now());
      if (rem.isNegative) {
        _endSession();
      } else {
        setState(() => _remaining = rem);
      }
    });
  }

  void _extendSession() {
    if (_pingCount <= 0) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _pingCount  = (_pingCount - 1).clamp(0, 99);
      _sessionEnd = _sessionEnd!.add(const Duration(minutes: 10));
      _remaining  = _sessionEnd!.difference(DateTime.now());
    });
  }

  void _addChatMessage(Message msg) {
    setState(() => _chatMessages.add(msg));
  }

  void _endSession({bool showPrompt = true}) {
    _countdown?.cancel();
    setState(() {
      _activeMatch  = null;
      _sessionEnd   = null;
      _remaining    = const Duration(minutes: 20);
      _chatMessages = [];
    });
    if (showPrompt && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showRadarPrompt());
    }
  }

  Future<void> _showRadarPrompt() async {
    if (!mounted) return;
    final stay = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _RadarPromptDialog(),
    );
    if (stay != null && mounted) {
      setState(() => _showOnRadar = stay);
    }
  }

  void _usePing() {
    setState(() => _pingCount = (_pingCount - 1).clamp(0, 99));
  }

  void _addPings(int n) {
    setState(() => _pingCount += n);
  }

  void _blockUser(Profile profile) {
    BlockedUsersStore.block(profile);
    _endSession(showPrompt: false);
  }

  void _openStore(BuildContext context) {
    Navigator.push(context, PageRouteBuilder(
      pageBuilder: (_, a, __) => PingStoreScreen(
        currentPings: _pingCount,
        onPingsPurchased: _addPings),
      transitionsBuilder: (_, a, __, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child),
      transitionDuration: const Duration(milliseconds: 320)));
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _refillTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ));
    final screens = [
      DiscoverScreen(
        onOpenChat: _activateSession,
        pingCount: _pingCount,
        onPingUsed: _usePing,
        hasActiveSession: _activeMatch != null,
        onGoToPings: () => setState(() { _prev = _idx; _idx = 1; }),
        onOpenStore: () => _openStore(context),
        blockedIds: BlockedUsersStore.blockedIds,
        selectedVenue: _selectedVenue,
        onVenueSelected: (v) => setState(() => _selectedVenue = v),
        showOnRadar: _showOnRadar,
        onRadarChanged: (v) => setState(() => _showOnRadar = v),
      ),
      PingScreen(
        activeMatch: _activeMatch,
        remaining: _remaining,
        pingCount: _pingCount,
        chatMessages: _chatMessages,
        onMessageSent: _addChatMessage,
        onExtend: _extendSession,
        onEnd: _endSession,
        onGoToDiscover: () => setState(() { _prev = _idx; _idx = 0; }),
        onBlock: _blockUser,
      ),
      ProfileScreen(
        onOpenStore: () => _openStore(context),
        showOnRadar: _showOnRadar,
        onRadarChanged: (v) => setState(() => _showOnRadar = v),
      ),
    ];
    return Scaffold(
      backgroundColor: AppColors.bg,
      extendBody: false,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) {
          final dir = _idx > _prev ? const Offset(0.05, 0) : const Offset(-0.05, 0);
          return FadeTransition(opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(begin: dir, end: Offset.zero).animate(anim),
              child: child));
        },
        child: KeyedSubtree(key: ValueKey(_idx), child: screens[_idx]),
      ),
      bottomNavigationBar: GlassNavBar(
        currentIndex: _idx,
        onTap: (i) {
          if (i == _idx) return;
          setState(() { _prev = _idx; _idx = i; });
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
//  RADAR PROMPT DIALOG
//  Shown after every session ends (manual or timed out)
// ─────────────────────────────────────────────────────────
class _RadarPromptDialog extends StatelessWidget {
  const _RadarPromptDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF0D001A),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
              color: AppColors.cyan.withValues(alpha: 0.25), width: 1.5),
          boxShadow: [
            BoxShadow(
                color: AppColors.cyan.withValues(alpha: 0.08),
                blurRadius: 32,
                spreadRadius: 4),
          ],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 52, height: 52,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.cyan, AppColors.violet],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.radar_rounded,
                color: Colors.white, size: 26),
          ),
          const SizedBox(height: 16),
          Text('Stay on the radar?',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.t1,
              )),
          const SizedBox(height: 8),
          Text(
            'Your Ping session just ended. Do you want to keep appearing on other people\'s Discover tab?',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 14,
              color: AppColors.t2,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 24),
          // Primary — Yes
          GestureDetector(
            onTap: () => Navigator.of(context).pop(true),
            child: Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [AppColors.cyan, AppColors.violet],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                boxShadow: neonGlow(AppColors.cyan, intensity: 0.4),
              ),
              child: Center(
                child: Text('Yes, keep me visible',
                    style: GoogleFonts.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    )),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Secondary — No
          GestureDetector(
            onTap: () => Navigator.of(context).pop(false),
            child: Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white.withValues(alpha: 0.05),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10)),
              ),
              child: Center(
                child: Text('No, hide me for now',
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.t2,
                    )),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text('You can change this anytime in Settings › Show on radar',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                  fontSize: 11, color: AppColors.t3)),
        ]),
      ),
    );
  }
}
