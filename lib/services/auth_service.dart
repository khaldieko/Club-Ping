import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/app_user.dart';
import 'notification_service.dart';

// ─────────────────────────────────────────────────────────
//  AuthService
//  Thin wrapper around FirebaseAuth. Firestore writes that
//  happen at signup completion live in signup_flow.dart.
//  Trusted field writes (pings, verified, etc.) are Cloud
//  Functions only — never written from this service.
// ─────────────────────────────────────────────────────────

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  String? get uid => _auth.currentUser?.uid;

  // ── Auth methods ────────────────────────────────────────

  Future<void> signInWithEmail(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
    notifyListeners();
  }

  Future<void> signOut() async {
    // Remove FCM token so this device stops receiving pushes after logout
    await NotificationService.instance.removeToken();
    await _auth.signOut();
    notifyListeners();
  }

  // ── Verification status ─────────────────────────────────
  // Per spec §4.6: chat unlocks immediately on submission,
  // re-locks only when status == 'rejected'.

  Future<VerificationStatus> verificationStatus() async {
    final u = _auth.currentUser;
    if (u == null) return VerificationStatus.unsubmitted;
    final snap = await _db.collection('users').doc(u.uid).get();
    if (!snap.exists) return VerificationStatus.unsubmitted;
    return AppUser.fromFirestore(snap).verificationStatus;
  }

  /// Returns true if the user can open a chat session.
  /// Per spec §4.6: verificationSubmitted = true AND status != rejected.
  Future<bool> canChat() async {
    final u = _auth.currentUser;
    if (u == null) return false;
    final snap = await _db.collection('users').doc(u.uid).get();
    if (!snap.exists) return false;
    return AppUser.fromFirestore(snap).canChat;
  }

  // ── Setup check ─────────────────────────────────────────

  /// After sign-in, call this to decide where to route the user.
  /// Returns true if signup flow is complete.
  Future<bool> isSetupComplete() async {
    final u = _auth.currentUser;
    if (u == null) return false;
    final snap = await _db.collection('users').doc(u.uid).get();
    if (!snap.exists) return false;
    return snap.data()?['setupComplete'] as bool? ?? false;
  }
}
