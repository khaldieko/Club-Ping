import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Future<void> signUpWithEmail(String email, String password, String name) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    await cred.user!.updateDisplayName(name);
    await _firestore.collection('users').doc(cred.user!.uid).set({
      'displayName': name,
      'email': email,
      'verified': false,
      'pendingVerification': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    notifyListeners();
  }

  Future<void> signInWithEmail(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
    notifyListeners();
  }

  Future<void> signOut() async {
    await _auth.signOut();
    notifyListeners();
  }

  // Returns: 'verified', 'pending', or 'unsubmitted'
  Future<String> verificationStatus() async {
    if (currentUser == null) return 'unsubmitted';
    final doc = await _firestore
        .collection('users')
        .doc(currentUser!.uid)
        .get();
    if (!doc.exists) return 'unsubmitted';
    final data = doc.data()!;
    if (data['verified'] == true) return 'verified';
    if (data['pendingVerification'] == true) return 'pending';
    return 'unsubmitted';
  }

  Future<bool> isVerified() async {
    return (await verificationStatus()) == 'verified';
  }

  Future<void> approveUser(String uid) async {
    await _firestore.collection('users').doc(uid).set({
      'verified': true,
      'verifiedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    notifyListeners();
  }
}