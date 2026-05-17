import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../services/chat_service.dart';
import 'current_user_provider.dart';

// ─────────────────────────────────────────────────────────
//  Chat Riverpod providers
//  Spec: BUILD_GUIDE.md §9.6 / BACKEND_SPEC.md §5.6
// ─────────────────────────────────────────────────────────

/// Real-time stream of the current user's active chat session.
/// Emits null when no session is active.
final activeChatSessionProvider = StreamProvider<ChatSession?>((ref) {
  final sessionId = ref.watch(currentUserProvider).value?.activeChatSessionId;
  if (sessionId == null) return Stream.value(null);
  return ChatService.watchSession(sessionId);
});

/// Real-time stream of messages in the active chat session (oldest first).
/// Emits empty list when no session is active.
final chatMessagesProvider = StreamProvider<List<ChatMessage>>((ref) {
  final sessionId = ref.watch(currentUserProvider).value?.activeChatSessionId;
  if (sessionId == null) return Stream.value([]);
  return ChatService.watchMessages(sessionId);
});

/// True when there is an active (non-ended) chat session.
final hasActiveChatProvider = Provider<bool>((ref) {
  return ref.watch(activeChatSessionProvider).value?.isActive ?? false;
});

/// Remaining time in the active session. Duration.zero if no session.
final sessionRemainingProvider = Provider<Duration>((ref) {
  return ref.watch(activeChatSessionProvider).value?.remaining ?? Duration.zero;
});

/// True when the session is in the 2-minute warning zone.
final sessionWarningZoneProvider = Provider<bool>((ref) {
  return ref.watch(activeChatSessionProvider).value?.warningZone ?? false;
});

/// Real-time stream of the match partner's AppUser doc during an active session.
/// Emits null when no session is active or partner doc not found.
final matchPartnerProvider = StreamProvider<AppUser?>((ref) {
  final session = ref.watch(activeChatSessionProvider).value;
  final myUid   = ref.watch(currentUidProvider);
  if (session == null || myUid == null) return Stream.value(null);
  final partnerUid = session.otherUid(myUid);
  if (partnerUid.isEmpty) return Stream.value(null);
  return FirebaseFirestore.instance
      .collection('users')
      .doc(partnerUid)
      .withConverter<AppUser>(
        fromFirestore: (snap, _) => AppUser.fromFirestore(snap),
        toFirestore: (_, __) => {},
      )
      .snapshots()
      .map((snap) => snap.exists ? snap.data() : null);
});
