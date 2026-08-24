import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_user.dart';
import '../models/models.dart';
import '../models/venue.dart' show VenueModel;
import '../painters/club_painters.dart';
import '../services/geofence_service.dart';
import '../services/swipe_service.dart';
import '../services/venue_service.dart';
import '../state/current_user_provider.dart';
import '../state/discover_provider.dart';
import '../state/venue_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  final VoidCallback? onOpenChat;
  final int pingCount;
  final VoidCallback? onPingUsed;
  final bool hasActiveSession;
  final VoidCallback? onGoToPings;
  final VoidCallback? onOpenStore;
  final bool                 showOnRadar;
  final ValueChanged<bool>?  onRadarChanged;
  const DiscoverScreen({
    super.key,
    this.onOpenChat,
    this.pingCount = 3,
    this.onPingUsed,
    this.hasActiveSession = false,
    this.onGoToPings,
    this.onOpenStore,
    this.showOnRadar = true,
    this.onRadarChanged,
  });
  @override ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  final _ctrl    = CardSwiperController();
  List<Profile>      _profiles   = [];
  List<DiscoverItem> _queueItems = []; // parallel to _profiles; carries type + pingRequestId
  bool _profilesLoaded = false;
  bool _empty    = false;
  bool _showMatch = false;
  String _matchName = '', _matchInitial = '';

  @override
  void initState() {
    super.initState();
    // No auto-restore of venue from currentVenueId.
    // The user must explicitly choose a venue every session — this triggers
    // checkInToVenue, which refreshes the presence doc and venueSessionId.
  }

  void _showVenuePicker() {
    HapticFeedback.selectionClick();
    final liveVenues = ref.read(venuesProvider).value ?? [];
    final selectedVenue = ref.read(selectedVenueProvider);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      isScrollControlled: true,
      // Use the sheet's own context for pop so we close only the sheet,
      // not the parent route (which would black-screen the app).
      builder: (sheetCtx) => _DiscoverVenuePickerSheet(
        venues: liveVenues,
        selected: selectedVenue,
        onSelect: (v) {
          Navigator.pop(sheetCtx);
          _onVenueSelected(v);
        },
      ),
    );
  }

  Future<void> _onVenueSelected(VenueModel venue) async {
    // Set venue optimistically so the UI transitions immediately.
    ref.read(selectedVenueIdProvider.notifier).state = venue.id;
    try {
      final pos = await GeofenceService.getCurrentPosition();
      // In debug mode pass the venue's own coordinates so the server-side
      // Haversine check always passes (simulator GPS ≠ real venue location).
      final lat = kDebugMode ? venue.lat : (pos?.latitude  ?? 0.0);
      final lng = kDebugMode ? venue.lng : (pos?.longitude ?? 0.0);
      await VenueService.checkIn(venueId: venue.id, lat: lat, lng: lng);
    } catch (e) {
      if (!mounted) return;
      // In debug mode keep the venue selected so the discover UI is testable
      // even if the CF emulator isn't running or throws a distance error.
      if (kDebugMode) {
        debugPrint('[DiscoverScreen] checkIn error (debug, ignored): $e');
        return;
      }
      ref.read(selectedVenueIdProvider.notifier).state = null;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not check in: $e',
            style: GoogleFonts.nunito(color: Colors.white)),
        backgroundColor: const Color(0xFF1A0035),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  bool _onSwipe(int prev, int? next, CardSwiperDirection dir) {
    // Guard: 0 pings and no unlimited pass → cancel the right-swipe entirely.
    // The card stays on screen and a prompt is shown to buy more pings.
    if (dir == CardSwiperDirection.right) {
      final hasUnlimited = ref.read(hasUnlimitedProvider);
      final balance      = ref.read(pingBalanceProvider);
      if (!hasUnlimited && balance <= 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Row(children: [
              const Icon(Icons.bolt_rounded, color: AppColors.cyan, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text(
                'You\'re out of pings! Get more to keep going.',
                style: GoogleFonts.nunito(color: Colors.white),
              )),
            ]),
            action: SnackBarAction(
              label: 'Buy',
              textColor: AppColors.cyan,
              onPressed: () => widget.onOpenStore?.call(),
            ),
            backgroundColor: const Color(0xFF1A0035),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ));
        });
        return false; // cancel swipe — card stays in place
      }
    }

    if (prev < _profiles.length) {
      final profile  = _profiles[prev];
      final item     = prev < _queueItems.length ? _queueItems[prev] : null;
      final venueId  = ref.read(selectedVenueIdProvider) ?? '';
      if (dir == CardSwiperDirection.right) {
        _doSwipeRight(profile, venueId, item: item);
      } else if (dir == CardSwiperDirection.left) {
        _doSwipeLeft(profile.id, venueId);
      }
    }
    if (next == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _empty = true);
      });
    }
    return true;
  }

  Future<void> _doSwipeRight(Profile profile, String venueId, {DiscoverItem? item}) async {
    if (venueId.isEmpty) return;
    // Optimistically exclude from the queue so the card never reappears,
    // matching the same pattern as _doSwipeLeft.
    ref.read(passedUidsProvider.notifier).update((s) => {...s, profile.id});
    try {
      // For both inbound pings and regular radar profiles, call swipeRight.
      // The CF detects any pending ping_request from targetUid → currentUser
      // and immediately creates a match + chat session when one is found.
      final result = await SwipeService.swipeRight(
        targetUid: profile.id,
        venueId: venueId,
      );
      if (result.matched && mounted) {
        setState(() {
          _showMatch    = true;
          _matchName    = profile.name;
          _matchInitial = profile.initial;
        });
      } else if (result.requiresVerification == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            const Icon(Icons.verified_user_rounded, color: AppColors.cyan, size: 16),
            const SizedBox(width: 8),
            Expanded(child: Text(
              "It's a match! Complete identity verification to start chatting.",
              style: GoogleFonts.nunito(color: Colors.white),
            )),
          ]),
          backgroundColor: const Color(0xFF1A0035),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } on FirebaseFunctionsException catch (e) {
      debugPrint('[swipeRight] FirebaseFunctionsException: code=${e.code} msg=${e.message} details=${e.details}');
      if (!mounted) return;
      final msg = switch (e.code) {
        'resource-exhausted'  => 'Not enough pings',
        'already-exists'      => 'You already pinged this person',
        'permission-denied'   => 'Cannot ping a blocked user',
        'failed-precondition' => e.message ?? 'Action not available right now',
        'unauthenticated'     => 'Please sign in again',
        _                     => 'Something went wrong (${e.code})',
      };
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg, style: GoogleFonts.nunito(color: Colors.white)),
        backgroundColor: const Color(0xFF1A0035),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    } catch (e) {
      debugPrint('[swipeRight] Unexpected error: $e');
    }
  }

  Future<void> _doSwipeLeft(String targetUid, String venueId) async {
    // Track the pass in memory immediately so the profile is excluded from the
    // queue if "Scan Again" is pressed before the session ends.
    ref.read(passedUidsProvider.notifier).update((s) => {...s, targetUid});

    if (venueId.isEmpty) return;
    try {
      await SwipeService.swipeLeft(targetUid: targetUid, venueId: venueId);
    } catch (_) {
      // best-effort
    }
  }

  @override
  Widget build(BuildContext context) {
    // No auto-restore of venue — the user must pick a venue every session.
    // Venue selection calls checkInToVenue, which creates a fresh presence
    // doc and venueSessionId. Restoring silently would skip that step and
    // leave stale presence docs active from the previous session.

    // Snapshot profiles once when discover queue is ready; re-snapshot on "Scan Again".
    ref.listen<AsyncValue<List<AppUser>>>(discoverProfilesProvider, (_, next) {
      if (_profilesLoaded || _empty || !next.hasValue || !mounted) return;
      final users = next.value!;
      if (users.isEmpty) {
        // Queue resolved but produced no profiles — either the radar is empty
        // or every radar user was filtered (blocked / already pinged / passed).
        // Guard on selectedVenueIdProvider (not currentVenueId) so this also
        // works in debug mode when the CF check-in failed but venue is selected.
        final hasVenue = ref.read(selectedVenueIdProvider) != null;
        if (hasVenue && ref.read(venueRadarUidsProvider).hasValue) {
          setState(() => _empty = true);
        }
        return;
      }
      setState(() {
        _profiles   = users.map(Profile.fromAppUser).toList();
        _queueItems = ref.read(discoverQueueProvider).take(30).toList();
        _profilesLoaded = true;
      });
    });

    // Transition to empty state once check-in is confirmed and the radar
    // has loaded with no profiles (avoids spinning forever when the venue
    // has no other users or when debug mode skips the CF).
    ref.listen<AsyncValue<List<String>>>(venueRadarUidsProvider, (_, next) {
      if (_profilesLoaded || _empty || !next.hasValue || !mounted) return;
      // Guard on selectedVenueIdProvider so this works even in debug mode
      // when CF check-in failed but the user has selected a venue in the UI.
      final hasVenue = ref.read(selectedVenueIdProvider) != null;
      if (!hasVenue) return;
      if (next.value!.isEmpty) {
        final hasPings =
            ref.read(inboundPingRequestsProvider).value?.isNotEmpty ?? false;
        if (!hasPings) setState(() => _empty = true);
      }
    });

    // ── Eager resolution ─────────────────────────────────────────────────
    // ref.listen fires only on *changes*. If venueRadarUidsProvider or
    // discoverProfilesProvider already hold their final value when the screen
    // first enters the loading state (e.g. the user was already checked in
    // from a previous session and the stream hasn't changed since), the
    // listeners above never fire → screen stays on "Loading the radar…" forever.
    // Watching both providers here guarantees a rebuild on every new emission,
    // and the post-frame callback applies the same transition logic as the
    // listeners so the two paths stay in sync.
    final radarNow    = ref.watch(venueRadarUidsProvider);
    final profilesNow = ref.watch(discoverProfilesProvider);
    if (!_profilesLoaded && !_empty) {
      if (profilesNow.hasValue && profilesNow.value!.isNotEmpty) {
        // Profiles are ready — load them.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _profilesLoaded) return;
          setState(() {
            _profiles   = profilesNow.value!.map(Profile.fromAppUser).toList();
            _queueItems = ref.read(discoverQueueProvider).take(30).toList();
            _profilesLoaded = true;
          });
        });
      } else if (radarNow.hasValue && profilesNow.hasValue && profilesNow.value!.isEmpty) {
        // Both radar and profiles streams have resolved, but the discover queue
        // is empty (radar is empty, OR all radar users are blocked/already-pinged).
        // Transition to empty state so the screen never stays on "Loading…" forever.
        // Use selectedVenueIdProvider (not currentVenueId) so debug-mode CF failures
        // don't leave the screen stuck.
        final hasVenue = ref.read(selectedVenueIdProvider) != null;
        if (hasVenue) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _profilesLoaded || _empty) return;
            setState(() => _empty = true);
          });
        }
      }
    }

    final navHeight    = MediaQuery.of(context).padding.bottom;
    final selectedVenue = ref.watch(selectedVenueProvider);

    if (widget.hasActiveSession) {
      return AnimatedClubBackground(
        showFullScene: false,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              _buildTopBar(),
              Expanded(child: _ActiveSessionBlocker(onGoToPings: widget.onGoToPings)),
              SizedBox(height: navHeight + 16),
            ]),
          ),
        ),
      );
    }

    if (!widget.showOnRadar) {
      return AnimatedClubBackground(
        showFullScene: false,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              _buildTopBar(),
              Expanded(child: _RadarOffBlocker(
                onTurnOn: () => widget.onRadarChanged?.call(true))),
              SizedBox(height: navHeight + 16),
            ]),
          ),
        ),
      );
    }

    return AnimatedClubBackground(
      showFullScene: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(children: [
          SafeArea(bottom: false, child: Column(children: [
            _buildTopBar(),
            if (!widget.showOnRadar)
              _RadarOffBanner(onTurnOn: () => widget.onRadarChanged?.call(true)),
            Expanded(child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: selectedVenue == null
                  ? _buildVenueSelection()
                  : _empty ? _buildEmpty()
                  : !_profilesLoaded
                      ? _buildLoadingProfiles()
                      : CardSwiper(
                controller: _ctrl,
                cardsCount: _profiles.length,
                numberOfCardsDisplayed: 1,
                isLoop: false,
                backCardOffset: const Offset(0, 24),
                scale: 0.95,
                padding: EdgeInsets.zero,
                allowedSwipeDirection:
                    const AllowedSwipeDirection.only(left: true, right: true),
                onSwipe: _onSwipe,
                cardBuilder: (ctx, idx, pctX, pctY) =>
                    RepaintBoundary(
                      child: HolographicProfileCard(
                        key: ValueKey(_profiles[idx].id),
                        profile: _profiles[idx],
                        percentX: pctX.toDouble(),
                        isNewHere: _profiles[idx].isNew,
                        onPing: () => _ctrl.swipe(CardSwiperDirection.right)))))),
            SizedBox(height: navHeight + 16),
          ])),
          if (_showMatch)
            MatchCelebrationOverlay(
              profileName: _matchName,
              profileInitial: _matchInitial,
              onChat: () {
                setState(() => _showMatch = false);
                widget.onOpenChat?.call();
              },
              onDismiss: () => setState(() => _showMatch = false)),
        ]),
      ),
    );
  }

  Widget _buildTopBar() {
    final venue = ref.watch(selectedVenueProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
      child: Row(children: [
        const NeonLogoSmall(),
        const Spacer(),
        if (venue != null)
          GestureDetector(
            onTap: _showVenuePicker,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.cyan.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.cyan.withValues(alpha: 0.35), width: 1.2),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(venue.name,
                  style: GoogleFonts.nunito(
                    fontSize: 12, fontWeight: FontWeight.w700,
                    color: Colors.white)),
                const SizedBox(width: 3),
                Icon(Icons.keyboard_arrow_down_rounded,
                    size: 16, color: Colors.white.withValues(alpha: 0.6)),
              ]),
            ),
          ),
        const SizedBox(width: 8),
        MicroTapScale(
          onTap: widget.onOpenStore,
          child: PingCountBadge(count: widget.pingCount)),
      ]));
  }

  Widget _buildLoadingProfiles() {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const CircularProgressIndicator(color: AppColors.cyan, strokeWidth: 2),
        const SizedBox(height: 18),
        Text('Loading the radar…',
          style: GoogleFonts.nunito(fontSize: 14, color: AppColors.t2)),
      ]),
    );
  }

  Widget _buildVenueSelection() {
    final venuesAsync = ref.watch(venuesProvider);
    final venues = venuesAsync.value ?? [];
    if (venuesAsync.isLoading && venues.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.cyan, strokeWidth: 2));
    }
    if (venuesAsync.hasError) {
      return Center(child: Text(
        'Could not load venues\n${venuesAsync.error}',
        textAlign: TextAlign.center,
        style: GoogleFonts.nunito(fontSize: 13, color: AppColors.t3)));
    }
    if (venues.isEmpty) {
      return Center(child: Text('No venues active right now',
        style: GoogleFonts.nunito(fontSize: 14, color: AppColors.t2)));
    }
    return Column(children: [
      const SizedBox(height: 24),
      Text('Where are you tonight?',
        style: GoogleFonts.nunito(
          fontSize: 22, fontWeight: FontWeight.w800,
          color: Colors.white)),
      const SizedBox(height: 6),
      Text('Choose a club to see who\'s there',
        style: GoogleFonts.nunito(
          fontSize: 14, color: Colors.white.withValues(alpha: 0.50))),
      const SizedBox(height: 24),
      Expanded(
        child: ListView.separated(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: venues.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final v = venues[i];
            return GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                _onVenueSelected(v);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(50),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10), width: 1),
                ),
                child: Row(children: [
                  Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.green,
                      boxShadow: [BoxShadow(
                        color: AppColors.green.withValues(alpha: 0.7),
                        blurRadius: 6)],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(v.name,
                        style: GoogleFonts.nunito(
                          fontSize: 16, fontWeight: FontWeight.w700,
                          color: Colors.white)),
                      Text(v.neighborhood,
                        style: GoogleFonts.nunito(
                          fontSize: 12, color: Colors.white.withValues(alpha: 0.40),
                          fontWeight: FontWeight.w500)),
                    ]),
                  ),
                  Row(children: [
                    Icon(Icons.people_rounded,
                      color: Colors.white.withValues(alpha: 0.50), size: 16),
                    const SizedBox(width: 5),
                    Text('${v.liveCount}',
                      style: GoogleFonts.nunito(
                        fontSize: 15, fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.70))),
                  ]),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }

  Widget _buildEmpty() {
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 100, height: 100,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.cyan.withValues(alpha: 0.3), width: 1.5),
          color: AppColors.cyan.withValues(alpha: 0.05)),
        child: const Icon(Icons.people_outline_rounded, size: 48, color: AppColors.t3)),
      const SizedBox(height: 20),
      Text("You've scanned everyone!", style: GoogleFonts.nunito(
        fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.t1,
        letterSpacing: jitteredTracking(11, -0.2))),
      const SizedBox(height: 8),
      Text('New people arrive constantly.', style: GoogleFonts.nunito(
        fontSize: 14, color: AppColors.t2)),
      const SizedBox(height: 28),
      GradientButton(label: 'Scan Again', height: 50,
        onPressed: () {
          // Clear in-session pass list so the queue is rebuilt from scratch.
          ref.read(passedUidsProvider.notifier).state = {};
          setState(() {
            _empty = false;
            _profilesLoaded = false;
            _profiles   = [];
            _queueItems = [];
          });
          // Snapshot the current provider values immediately after the setState
          // so newly arrived users (already in the radar stream but blocked by
          // _profilesLoaded=true) are picked up without waiting for a new
          // stream emission. If the stream is still loading we fall through and
          // let ref.listen / the build-time guard handle the transition.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _profilesLoaded) return;
            final queue        = ref.read(discoverQueueProvider);
            final profilesNow  = ref.read(discoverProfilesProvider);
            if (profilesNow.hasValue && profilesNow.value!.isNotEmpty) {
              setState(() {
                _profiles       = profilesNow.value!.map(Profile.fromAppUser).toList();
                _queueItems     = queue.take(30).toList();
                _profilesLoaded = true;
              });
            }
          });
        }),
    ]));
  }
}

// ─────────────────────────────────────────────────────────
//  ACTIVE SESSION BLOCKER
//  Shown on Discover tab when a Ping session is in progress
// ─────────────────────────────────────────────────────────
class _ActiveSessionBlocker extends StatefulWidget {
  final VoidCallback? onGoToPings;
  const _ActiveSessionBlocker({this.onGoToPings});
  @override State<_ActiveSessionBlocker> createState() => _ActiveSessionBlockerState();
}

class _ActiveSessionBlockerState extends State<_ActiveSessionBlocker>
    with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _rotate;
  late final AnimationController _float;

  @override
  void initState() {
    super.initState();
    _pulse  = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _rotate = AnimationController(vsync: this, duration: const Duration(seconds: 8))
      ..repeat();
    _float  = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    _rotate.dispose();
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedBuilder(
            animation: Listenable.merge([_pulse, _float, _rotate]),
            builder: (_, __) {
              final pulseVal  = _pulse.value;
              final floatVal  = _float.value;
              final rotateVal = _rotate.value;
              return Transform.translate(
                offset: Offset(0, -8 + floatVal * 16),
                child: SizedBox(
                  width: 180,
                  height: 180,
                  child: Stack(alignment: Alignment.center, children: [
                    Transform.rotate(
                      angle: rotateVal * 2 * math.pi,
                      child: CustomPaint(
                        size: const Size(180, 180),
                        painter: _SpinningRingPainter(opacity: 0.25 + pulseVal * 0.15),
                      ),
                    ),
                    Container(
                      width: 100 + pulseVal * 18,
                      height: 100 + pulseVal * 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.magenta.withValues(alpha: 0.35 + pulseVal * 0.25),
                            blurRadius: 40 + pulseVal * 30,
                            spreadRadius: 10 + pulseVal * 10,
                          ),
                          BoxShadow(
                            color: AppColors.cyan.withValues(alpha: 0.15 + pulseVal * 0.15),
                            blurRadius: 60,
                            spreadRadius: 0,
                          ),
                        ],
                        gradient: RadialGradient(colors: [
                          AppColors.magenta.withValues(alpha: 0.25 + pulseVal * 0.15),
                          AppColors.violet.withValues(alpha: 0.1),
                          Colors.transparent,
                        ]),
                      ),
                    ),
                    ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (bounds) => const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.cyan, AppColors.magenta, AppColors.violet],
                      ).createShader(bounds),
                      child: const Icon(Icons.bolt_rounded, size: 88),
                    ),
                  ]),
                ),
              );
            },
          ),
          const SizedBox(height: 32),
          Text(
            'Why are you\nstill here?',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: AppColors.t1,
              height: 1.1,
              shadows: [
                Shadow(color: AppColors.magenta.withValues(alpha: 0.8), blurRadius: 12),
                Shadow(color: AppColors.magenta.withValues(alpha: 0.4), blurRadius: 28),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Your Ping is waiting for you.\nEnd your current session to\nresume swiping.',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 15,
              color: AppColors.t2,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, child) => Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.magenta.withValues(alpha: 0.35 + _pulse.value * 0.2),
                    blurRadius: 20 + _pulse.value * 12,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: child,
            ),
            child: GradientButton(
              label: '⚡  Go to My Ping',
              height: 54,
              onPressed: () {
                HapticFeedback.mediumImpact();
                widget.onGoToPings?.call();
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class _SpinningRingPainter extends CustomPainter {
  final double opacity;
  const _SpinningRingPainter({required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = size.width / 2 - 4;
    const dashes = 12;
    const dashAngle = math.pi * 2 / dashes;
    const gap = 0.3;
    final paint = Paint()
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < dashes; i++) {
      final startAngle = i * dashAngle;
      const sweepAngle = dashAngle - gap;
      final t = i / dashes;
      paint.color = Color.lerp(AppColors.cyan, AppColors.magenta, t)!.withValues(alpha: opacity);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        startAngle, sweepAngle, false, paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SpinningRingPainter old) => old.opacity != opacity;
}

// ─────────────────────────────────────────────────────────
//  VENUE PICKER BOTTOM SHEET (Discover tab)
// ─────────────────────────────────────────────────────────
class _DiscoverVenuePickerSheet extends StatelessWidget {
  final List<VenueModel> venues;
  final VenueModel? selected;
  final void Function(VenueModel) onSelect;
  const _DiscoverVenuePickerSheet({
    required this.venues,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF180030).withValues(alpha: 0.92),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.12), width: 1),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
              20, 12, 20, MediaQuery.of(context).padding.bottom + 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 36, height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(children: [
              Text('SELECT VENUE',
                style: GoogleFonts.nunito(
                  fontSize: 11, fontWeight: FontWeight.w700,
                  letterSpacing: 3.0,
                  color: AppColors.cyan.withValues(alpha: 0.80))),
            ]),
            const SizedBox(height: 14),
            ...venues.map((v) => _DiscoverVenueRow(
                  venueId: v.id,
                  venueName: v.name,
                  neighborhood: v.neighborhood,
                  liveCount: v.liveCount,
                  isSelected: v.id == selected?.id,
                  onTap: () => onSelect(v),
                )),
          ]),
        ),
      ),
    );
  }
}

class _DiscoverVenueRow extends StatelessWidget {
  final String venueId, venueName, neighborhood;
  final int liveCount;
  final bool isSelected;
  final VoidCallback onTap;
  const _DiscoverVenueRow({
    required this.venueId, required this.venueName, required this.neighborhood,
    required this.liveCount, required this.isSelected, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.cyan.withValues(alpha: 0.10)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(50),
          border: Border.all(
            color: isSelected
                ? AppColors.cyan.withValues(alpha: 0.45)
                : Colors.white.withValues(alpha: 0.08),
            width: isSelected ? 1.3 : 1.0,
          ),
          boxShadow: isSelected
              ? [BoxShadow(
                  color: AppColors.cyan.withValues(alpha: 0.12),
                  blurRadius: 14)]
              : null,
        ),
        child: Row(children: [
          Container(
            width: 7, height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? AppColors.cyan : AppColors.green,
              boxShadow: [BoxShadow(
                  color: (isSelected ? AppColors.cyan : AppColors.green)
                      .withValues(alpha: 0.7),
                  blurRadius: 6)],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(venueName,
                style: GoogleFonts.nunito(
                  fontSize: 15, fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.80))),
              Text(neighborhood,
                style: GoogleFonts.nunito(
                  fontSize: 12, color: Colors.white.withValues(alpha: 0.38),
                  fontWeight: FontWeight.w500)),
            ]),
          ),
          Row(children: [
            Icon(Icons.people_rounded,
                color: Colors.white.withValues(alpha: 0.50), size: 15),
            const SizedBox(width: 4),
            Text('$liveCount',
              style: GoogleFonts.nunito(
                fontSize: 14, fontWeight: FontWeight.w700,
                color: isSelected ? AppColors.cyan : Colors.white.withValues(alpha: 0.60))),
          ]),
          if (isSelected) ...[
            const SizedBox(width: 10),
            const Icon(Icons.check_circle_rounded, color: AppColors.cyan, size: 18),
          ],
        ]),
      ),
    );
  }
}

// ── Radar off full blocker ──────────────────────────────────
class _RadarOffBlocker extends StatelessWidget {
  final VoidCallback onTurnOn;
  const _RadarOffBlocker({required this.onTurnOn});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.magenta.withValues(alpha: 0.12),
              border: Border.all(
                  color: AppColors.magenta.withValues(alpha: 0.4), width: 1.5),
            ),
            child: const Icon(Icons.visibility_off_rounded,
                color: AppColors.magenta, size: 32),
          ),
          const SizedBox(height: 20),
          Text('You\'re off the radar',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.t1,
              )),
          const SizedBox(height: 10),
          Text(
            'Turn on Show on radar to start discovering people in the club and let them find you too.',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 14,
              color: AppColors.t2,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: onTurnOn,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: const LinearGradient(
                  colors: [AppColors.cyan, AppColors.violet],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                boxShadow: neonGlow(AppColors.cyan, intensity: 0.45),
              ),
              child: Text('Turn on radar',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  )),
            ),
          ),
        ]),
      ),
    );
  }
}

// ── Radar off banner ────────────────────────────────────────
class _RadarOffBanner extends StatelessWidget {
  final VoidCallback onTurnOn;
  const _RadarOffBanner({required this.onTurnOn});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.magenta.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.magenta.withValues(alpha: 0.45)),
      ),
      child: Row(children: [
        const Icon(Icons.visibility_off_rounded,
            color: AppColors.magenta, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text('You\'re hidden from Discover',
              style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.magenta)),
        ),
        GestureDetector(
          onTap: onTurnOn,
          child: Text('Turn on',
              style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.cyan)),
        ),
      ]),
    );
  }
}
