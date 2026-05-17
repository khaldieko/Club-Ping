import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

// ─────────────────────────────────────────────────────────
//  VerificationService
//  Spec: BACKEND_SPEC.md §5.2 / BUILD_GUIDE.md §16
//
//  All writes go through the submitVerification Cloud Function.
//  The client uploads to Storage first, then passes the paths to the CF.
//  The CF creates verifications/{uid} and sets verificationSubmitted = true.
//  Returns immediately — user does not wait for mod review.
// ─────────────────────────────────────────────────────────

class VerificationService {
  static final _functions = FirebaseFunctions.instance;
  static final _storage = FirebaseStorage.instance;
  static final _auth = FirebaseAuth.instance;

  /// Upload [idFile] and [selfie] to Storage, then call submitVerification CF.
  /// Throws on upload failure or CF error.
  static Future<void> submitVerification({
    required File idFile,
    required File selfie,
    void Function(double)? onProgress,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('Not authenticated');

    // 1. Upload ID document
    final idRef = _storage.ref('verifications/$uid/id.jpg');
    final idTask = idRef.putFile(idFile);
    idTask.snapshotEvents.listen((event) {
      final progress =
          event.bytesTransferred / (event.totalBytes == 0 ? 1 : event.totalBytes);
      onProgress?.call(progress * 0.5); // first 50%
    });
    await idTask;

    // 2. Upload selfie
    final selfieRef = _storage.ref('verifications/$uid/selfie.jpg');
    final selfieTask = selfieRef.putFile(selfie);
    selfieTask.snapshotEvents.listen((event) {
      final progress =
          event.bytesTransferred / (event.totalBytes == 0 ? 1 : event.totalBytes);
      onProgress?.call(0.5 + progress * 0.5); // second 50%
    });
    await selfieTask;

    // 3. Call the Cloud Function with the storage paths
    final callable = _functions.httpsCallable('submitVerification');
    await callable.call<Map<String, dynamic>>({
      'idDocStoragePath': idRef.fullPath,
      'selfieStoragePath': selfieRef.fullPath,
    });
  }

  /// Stream the current user's verification status from Firestore.
  static Stream<Map<String, dynamic>?> verificationStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return FirebaseFirestore.instance
        .collection('verifications')
        .doc(uid)
        .snapshots()
        .map((s) => s.exists ? s.data() : null);
  }
}
