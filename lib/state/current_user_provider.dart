import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_user.dart';

// ─────────────────────────────────────────────────────────
//  currentUserProvider
//  Real-time stream of the authenticated user's Firestore doc.
//  Spec: BUILD_GUIDE.md §9.3
//
//  Usage in a widget:
//    final user = ref.watch(currentUserProvider).value;
// ─────────────────────────────────────────────────────────

/// Emits the Firebase Auth [User] or null when auth state changes.
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

/// Emits the full [AppUser] Firestore doc, or null when signed out.
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  final authState = ref.watch(authStateProvider);

  return authState.when(
    data: (firebaseUser) {
      if (firebaseUser == null) return Stream.value(null);
      return FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid)
          .withConverter<AppUser>(
            fromFirestore: (snap, _) => AppUser.fromFirestore(snap),
            toFirestore: (_, __) => {},
          )
          .snapshots()
          .map((snap) => snap.exists ? snap.data() : null);
    },
    loading: () => Stream.value(null),
    error: (_, __) => Stream.value(null),
  );
});

/// Convenience: the current user's UID or null.
final currentUidProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).value?.uid;
});

/// Convenience: ping balance derived from the user doc.
final pingBalanceProvider = Provider<int>((ref) {
  return ref.watch(currentUserProvider).value?.pings ?? 0;
});

/// Convenience: whether the user can open a chat session.
/// Per spec §4.6: verificationSubmitted = true AND status != rejected.
final canChatProvider = Provider<bool>((ref) {
  return ref.watch(currentUserProvider).value?.canChat ?? false;
});

/// The DateTime when the unlimited ping pass expires (null if not active).
final unlimitedUntilProvider = Provider<DateTime?>((ref) {
  return ref.watch(currentUserProvider).value?.unlimitedUntil;
});

/// True while the user has an active unlimited ping pass.
final hasUnlimitedProvider = Provider<bool>((ref) {
  final until = ref.watch(unlimitedUntilProvider);
  if (until == null) return false;
  return until.isAfter(DateTime.now());
});
