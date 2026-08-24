import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/notification_service.dart';
import '../state/chat_provider.dart';
import '../state/current_user_provider.dart';
import '../state/discover_provider.dart';
import '../state/venue_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'discover_screen.dart';
import 'ping_screen.dart';
import 'ping_store_screen.dart';
import 'profile_screen.dart';

// ─────────────────────────────────────────────────────────
//  MAIN SHELL v6 — Riverpod-driven session state
//  Local state: tab index + selected venue (UI preferences only).
//  All session/ping/chat data comes from Firebase via providers.
// ─────────────────────────────────────────────────────────
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _idx = 0, _prev = 0;

  @override
  void initState() {
    super.initState();
    // Defer provider writes until after the first frame — writing to a
    // StateProvider synchronously in initState throws during widget build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Clear session UI state on every login so a new user always sees the
      // venue picker and a clean discover queue, not the previous user's state.
      ref.read(selectedVenueIdProvider.notifier).state = null;
      ref.read(passedUidsProvider.notifier).state = {};
    });
    // Register push-driven deep-link handler (Phase 7)
    NotificationService.instance.setDeepLinkHandler(_handleDeepLink);
  }

  @override
  void dispose() {
    NotificationService.instance.clearDeepLinkHandler();
    super.dispose();
  }

  // ── Deep link routing (Phase 7) ──────────────────────────
  void _handleDeepLink(String deepLink) {
    if (!mounted) return;
    final uri = Uri.tryParse(deepLink);
    if (uri == null) return;

    // clubping://chat/{sessionId}  → Pings tab
    if (uri.host == 'chat') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(1));
      return;
    }
    // clubping://discover → Discover tab
    if (uri.host == 'discover') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(0));
      return;
    }
    // clubping://profile → Profile tab
    if (uri.host == 'profile') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(2));
      return;
    }
    // clubping://verify → Profile tab (user can tap verify from there)
    if (uri.host == 'verify') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(2));
      return;
    }
    // clubping://venue/{venueId} → Discover tab (venue re-selection handled by user)
    if (uri.host == 'venue') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(0));
      return;
    }
  }

  // ── Tab switching ────────────────────────────────────────
  void _goTo(int i) {
    if (i == _idx) return;
    setState(() { _prev = _idx; _idx = i; });
  }

  // ── Store modal ─────────────────────────────────────────
  void _openStore(BuildContext ctx) {
    Navigator.push(ctx, PageRouteBuilder(
      pageBuilder: (_, a, __) => const PingStoreScreen(),
      transitionsBuilder: (_, a, __, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child),
      transitionDuration: const Duration(milliseconds: 320)));
  }

  // ── Radar write ─────────────────────────────────────────
  void _writeRadar(bool value) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .update({'showOnRadar': value});
  }

  // ── Post-session radar prompt ────────────────────────────
  Future<void> _showRadarPrompt() async {
    if (!mounted) return;
    final stay = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _RadarPromptDialog(),
    );
    if (stay != null) _writeRadar(stay);
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ));

    // Activate the 30-second GPS heartbeat while the user is checked in.
    ref.watch(heartbeatProvider);

    final pingCount   = ref.watch(pingBalanceProvider);
    final showOnRadar = ref.watch(currentUserProvider).value?.showOnRadar ?? true;
    final hasSession  = ref.watch(hasActiveChatProvider);

    // Auto-switch to Pings tab when a session starts; show radar prompt on end
    ref.listen(activeChatSessionProvider, (prev, next) {
      final prevData = prev?.value;
      final nextData = next.value;

      // New active session → jump to Pings tab
      if ((prevData == null || prevData.isEnded) && nextData?.isActive == true) {
        WidgetsBinding.instance.addPostFrameCallback(
            (_) => setState(() { _prev = _idx; _idx = 1; }));
      }

      // Session just ended → radar prompt
      if (prevData?.isActive == true && nextData?.isEnded == true) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _showRadarPrompt());
      }
    });

    final screens = [
      DiscoverScreen(
        pingCount:        pingCount,
        hasActiveSession: hasSession,
        onGoToPings:      () => _goTo(1),
        onOpenStore:      () => _openStore(context),
        showOnRadar:      showOnRadar,
        onRadarChanged:   _writeRadar,
        onOpenChat:       () => _goTo(1),
        onPingUsed: null,
      ),
      PingScreen(
        onGoToDiscover: () => _goTo(0),
      ),
      ProfileScreen(
        onOpenStore:   () => _openStore(context),
        showOnRadar:   showOnRadar,
        onRadarChanged: _writeRadar,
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
          final dir = _idx > _prev
              ? const Offset(0.05, 0)
              : const Offset(-0.05, 0);
          return FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(begin: dir, end: Offset.zero)
                  .animate(anim),
              child: child));
        },
        child: KeyedSubtree(key: ValueKey(_idx), child: screens[_idx]),
      ),
      bottomNavigationBar: GlassNavBar(
        currentIndex: _idx,
        onTap: _goTo,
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
            "Your Ping session just ended. Do you want to keep appearing on other people's Discover tab?",
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 14,
              color: AppColors.t2,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 24),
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
