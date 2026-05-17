import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';

// ─────────────────────────────────────────────────────────
//  ChatService
//  Spec: BUILD_GUIDE.md §12.6 / BACKEND_SPEC.md §5.6
//
//  Reads:  Firestore realtime streams (client-allowed)
//  Writes: Cloud Functions only (pings debit + session state)
//  Messages: direct client writes to sub-collection (rules-guarded)
// ─────────────────────────────────────────────────────────

class ChatService {
  static final _db        = FirebaseFirestore.instance;
  static final _functions = FirebaseFunctions.instance;
  static final _auth      = FirebaseAuth.instance;

  // ── Realtime streams ─────────────────────────────────────

  /// Stream of the active chat session doc.
  static Stream<ChatSession?> watchSession(String sessionId) {
    return _db
        .collection('chat_sessions')
        .doc(sessionId)
        .withConverter<ChatSession>(
          fromFirestore: (snap, _) => ChatSession.fromFirestore(snap),
          toFirestore: (_, __) => {},
        )
        .snapshots()
        .map((snap) => snap.exists ? snap.data() : null);
  }

  /// Stream of messages in a session, ordered oldest-first.
  static Stream<List<ChatMessage>> watchMessages(String sessionId) {
    return _db
        .collection('chat_sessions')
        .doc(sessionId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ChatMessage.fromFirestore(d))
            .toList());
  }

  // ── Client writes (messages only) ────────────────────────

  /// Send a text message. Firestore rules enforce senderId == auth.uid.
  static Future<void> sendMessage({
    required String sessionId,
    required String text,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('Not authenticated.');
    if (text.trim().isEmpty) return;

    await _db
        .collection('chat_sessions')
        .doc(sessionId)
        .collection('messages')
        .add(ChatMessage(
          id: '',
          senderId: uid,
          text: text.trim(),
          createdAt: DateTime.now(), // server timestamp overrides via toFirestore
        ).toFirestore());
  }

  // ── Cloud Function calls ──────────────────────────────────

  /// Extend session by 10 minutes. Costs 1 ping.
  /// Returns new [endsAt] datetime.
  static Future<DateTime> extendSession(String sessionId) async {
    final callable = _functions.httpsCallable('extendChatSession');
    final result = await callable.call<Map<String, dynamic>>({
      'sessionId': sessionId,
    });
    final data = Map<String, dynamic>.from(result.data);
    return DateTime.parse(data['endsAt'] as String);
  }

  /// End session manually. Server triggers onChatSessionEnd cleanup.
  static Future<void> endSession(String sessionId) async {
    final callable = _functions.httpsCallable('endChatSession');
    await callable.call<void>({
      'sessionId': sessionId,
      'reason': 'manual',
    });
  }
}
