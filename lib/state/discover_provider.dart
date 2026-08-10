import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_user.dart';
import '../models/ping_request.dart';
import 'current_user_provider.dart';

// ─────────────────────────────────────────────────────────
//  Block filters (Phase 9)
//  Two separate streams because Firestore can't query
//  "blockerUid == me OR blockedUid == me" in one call.
// ─────────────────────────────────────────────────────────

/// Uids that the current user has blocked.
final blockedByMeProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value({});
  return FirebaseFirestore.instance
      .collection('blocks')
      .where('blockerUid', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map((d) => d.data()['blockedUid'] as String).toSet());
});

/// Uids that have blocked the current user.
final blockedMeProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value({});
  return FirebaseFirestore.instance
      .collection('blocks')
      .where('blockedUid', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map((d) => d.data()['blockerUid'] as String).toSet());
});

/// Combined set of all blocked uids (both directions).
/// Used to filter the discover queue and any profile lists.
final allBlockedUidsProvider = Provider<Set<String>>((ref) {
  final byMe = ref.watch(blockedByMeProvider).value ?? {};
  final me   = ref.watch(blockedMeProvider).value ?? {};
  return {...byMe, ...me};
});

// ─────────────────────────────────────────────────────────
//  discoverProvider
//  Spec: BUILD_GUIDE.md §9.5 / BACKEND_SPEC.md §5.5
//
//  Priority queue rule:
//    Incoming pending ping_requests (right-swipes TO the user)
//    appear at the FRONT of the discover stack.
//    Scoped to the current venueSessionId so stale pings
//    from old sessions are never shown.
//
//  Returns a list of [DiscoverItem] — each is either a
//  pending inbound ping_request or a venue roster profile uid.
// ─────────────────────────────────────────────────────────

enum DiscoverItemType { inboundPing, venueProfile }

class DiscoverItem {
  final DiscoverItemType type;

  /// For [inboundPing]: the uid of the person who pinged us.
  /// For [venueProfile]: the uid of a user on the venue radar.
  final String targetUid;

  /// Non-null for inbound pings — the ping_request doc id.
  final String? pingRequestId;

  const DiscoverItem({
    required this.type,
    required this.targetUid,
    this.pingRequestId,
  });
}

/// Stream of toUids that the current user has already right-swiped at the
/// current venue.  Used to permanently remove pinged profiles from Discover.
final outboundPingUidsProvider = StreamProvider<Set<String>>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null || user.currentVenueId == null) return Stream.value({});
  return FirebaseFirestore.instance
      .collection('ping_requests')
      .where('fromUid', isEqualTo: user.uid)
      .where('venueId', isEqualTo: user.currentVenueId)
      .snapshots()
      .map((snap) => snap.docs
          .map((d) => d.data()['toUid'] as String)
          .toSet());
});

/// Stream of inbound pending ping_requests for the current user's venue session.
/// These render at the FRONT of the swipe stack.
///
/// Query strategy:
///   When [currentVenueSessionId] is set (normal path after CF check-in),
///   scope to the session so stale pings from prior visits don't bleed through.
///   When it is null (debug mode where the CF emulator is not running, or the
///   check-in is in-flight), fall back to venue-level scoping so inbound pings
///   still surface during development and testing.
final inboundPingRequestsProvider = StreamProvider<List<PingRequest>>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null || user.currentVenueId == null) {
    return Stream.value([]);
  }

  Query<Map<String, dynamic>> q = FirebaseFirestore.instance
      .collection('ping_requests')
      .where('toUid', isEqualTo: user.uid)
      .where('venueId', isEqualTo: user.currentVenueId)
      .where('status', isEqualTo: 'pending');

  if (user.currentVenueSessionId != null) {
    // Narrow to the current session when available (preferred).
    q = q.where('venueSessionId', isEqualTo: user.currentVenueSessionId);
  }

  return q
      .orderBy('createdAt', descending: false)
      .snapshots()
      .map((snap) =>
          snap.docs.map((d) => PingRequest.fromFirestore(d)).toList());
});

/// Stream of uids currently on the venue radar (showOnRadar=true, same venue),
/// excluding the current user.
///
/// Ordering note: sorted client-side by lastSeenAt ASC (oldest first — people
/// who've been there longest appear earlier in the swipe stack).  The Firestore
/// query intentionally avoids an orderBy clause because the required composite
/// index (showOnRadar + lastSeenAt) on the venue_presence subcollection is not
/// reliably available in the emulator, which causes the query to fail silently
/// and return an empty radar.  Single-field equality filters need no index.
final venueRadarUidsProvider = StreamProvider<List<String>>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null || user.currentVenueId == null) {
    return Stream.value([]);
  }

  return FirebaseFirestore.instance
      .collection('venue_presence')
      .doc(user.currentVenueId)
      .collection('users')
      .where('showOnRadar', isEqualTo: true)
      .snapshots()
      .map((snap) {
        // Sort client-side: oldest lastSeenAt first (matches original Firestore ordering)
        final docs = snap.docs.toList()
          ..sort((a, b) {
            final aMs = (a.data()['lastSeenAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
            final bMs = (b.data()['lastSeenAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
            return aMs.compareTo(bMs);
          });
        return docs
            .map((d) => d.id)
            .where((uid) => uid != user.uid)
            .toList();
      });
});

/// Batch-loads AppUser profiles for the discover queue in priority order.
/// Preserves the priority ordering from [discoverQueueProvider] (inbound pings first).
final discoverProfilesProvider = StreamProvider<List<AppUser>>((ref) {
  final queue = ref.watch(discoverQueueProvider);
  if (queue.isEmpty) return Stream.value([]);
  final uids = queue.map((i) => i.targetUid).take(30).toList();
  return FirebaseFirestore.instance
      .collection('users')
      .where(FieldPath.documentId, whereIn: uids)
      .snapshots()
      .map((snap) {
        final userMap = {
          for (final d in snap.docs) d.id: AppUser.fromFirestore(d),
        };
        return uids
            .map((uid) => userMap[uid])
            .whereType<AppUser>()
            .toList();
      });
});

/// UIDs the current user has left-swiped (passed) in the current discover
/// session.  Updated by the screen on every left-swipe; reset to {} when
/// "Scan Again" is pressed.  Keeps passed profiles out of the queue without
/// requiring a server round-trip per pass.
final passedUidsProvider = StateProvider<Set<String>>((_) => {});

/// Combined priority-ordered discover queue, with blocked, already-pinged,
/// and in-session passed users filtered out.  Inbound pings first, then
/// radar profiles (deduped).
///
/// Filter rules:
///   - Current user never appears (venueRadarUidsProvider already excludes self).
///   - Blocked users (either direction) are excluded.
///   - Users the current user has already right-swiped this venue session are
///     excluded (outboundPingUidsProvider).
///   - Users the current user has left-swiped this discover session are
///     excluded (passedUidsProvider) — prevents reappearance on "Scan Again".
///   - Inbound pings appear at the FRONT of the queue (priority), even when
///     the sender is offline / not on the live radar.
final discoverQueueProvider = Provider<List<DiscoverItem>>((ref) {
  final inbound       = ref.watch(inboundPingRequestsProvider).value ?? [];
  final radar         = ref.watch(venueRadarUidsProvider).value ?? [];
  final blocked       = ref.watch(allBlockedUidsProvider);
  final alreadyPinged = ref.watch(outboundPingUidsProvider).value ?? {};
  final passed        = ref.watch(passedUidsProvider);

  // Combined skip set: right-swiped outbound + in-session left-swipes.
  final skip = alreadyPinged.union(passed);

  final inboundUids = inbound
      .map((p) => p.fromUid)
      .where((uid) => !blocked.contains(uid) && !skip.contains(uid))
      .toSet();

  return <DiscoverItem>[
    // Priority: inbound pings at front (even if sender is not on live radar)
    for (final ping in inbound)
      if (!blocked.contains(ping.fromUid) && !skip.contains(ping.fromUid))
        DiscoverItem(
          type: DiscoverItemType.inboundPing,
          targetUid: ping.fromUid,
          pingRequestId: ping.id,
        ),
    // Radar profiles: skip blocked, already-skipped, and already-in-inbound
    for (final uid in radar)
      if (!blocked.contains(uid) &&
          !skip.contains(uid) &&
          !inboundUids.contains(uid))
        DiscoverItem(
          type: DiscoverItemType.venueProfile,
          targetUid: uid,
        ),
  ];
});
