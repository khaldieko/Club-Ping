import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────
//  ChatMessage — maps to chat_sessions/{sessionId}/messages/{id}
//  Spec: BUILD_GUIDE.md §11.7 / BACKEND_SPEC.md §4.7
//
//  Client may CREATE (not update/delete). senderId must equal auth.uid.
//  Deleted server-side by onChatSessionEnd CF the moment session ends.
//  Archived to archived_messages/ before deletion (admin-only readable).
// ─────────────────────────────────────────────────────────

enum MediaType { image, video }

class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final String? mediaUrl;
  final MediaType? mediaType;
  final DateTime createdAt;
  final List<String> readBy;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    this.mediaUrl,
    this.mediaType,
    required this.createdAt,
    this.readBy = const [],
  });

  bool get hasMedia => mediaUrl != null && mediaUrl!.isNotEmpty;

  bool isReadBy(String uid) => readBy.contains(uid);

  static MediaType? _parseMedia(String? s) {
    switch (s) {
      case 'image': return MediaType.image;
      case 'video': return MediaType.video;
      default:      return null;
    }
  }

  factory ChatMessage.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return ChatMessage(
      id: doc.id,
      senderId: d['senderId'] as String,
      text: d['text'] as String? ?? '',
      mediaUrl: d['mediaUrl'] as String?,
      mediaType: _parseMedia(d['mediaType'] as String?),
      createdAt: (d['createdAt'] as Timestamp).toDate(),
      readBy: List<String>.from(d['readBy'] as List? ?? []),
    );
  }

  // Used by the client to create a new message.
  // senderId is always the current user; Firestore security rules enforce this.
  Map<String, dynamic> toFirestore() => {
    'senderId': senderId,
    'text': text,
    'mediaUrl': mediaUrl,
    'mediaType': switch (mediaType) {
      MediaType.image => 'image',
      MediaType.video => 'video',
      null => null,
    },
    'createdAt': FieldValue.serverTimestamp(),
    'readBy': readBy,
  };
}
