import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  void _endSession() {
    _countdown?.cancel();
    setState(() {
      _activeMatch  = null;
      _sessionEnd   = null;
      _remaining    = const Duration(minutes: 20);
      _chatMessages = [];
    });
  }

  void _usePing() {
    setState(() => _pingCount = (_pingCount - 1).clamp(0, 99));
  }

  void _addPings(int n) {
    setState(() => _pingCount += n);
  }

  void _blockUser(Profile profile) {
    BlockedUsersStore.block(profile);
    _endSession();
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
      ProfileScreen(onOpenStore: () => _openStore(context)),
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
