import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

// ─────────────────────────────────────────────────────────
//  AppUser — maps to users/{uid} in Firestore
//  Spec: BUILD_GUIDE.md §11.1 / BACKEND_SPEC.md §4.1
//
//  IMMUTABLE value object. To update, use copyWith().
//  Never write sensitive fields (pings, verified, currentVenueId,
//  activeChatSessionId) from the client — Cloud Functions only.
// ─────────────────────────────────────────────────────────

// ── Debug: Storage emulator URL normalisation ──────────────────
// When testing on a physical device the Storage emulator URL stored in
// Firestore may contain a stale LAN IP (e.g. 172.20.10.10) that no longer
// resolves.  In debug builds we rewrite any emulator URL's host to the
// currently configured emulator host so photos load correctly.
const String _kDebugEmulatorStorageHost = '192.168.1.70';
const int    _kStorageEmulatorPort      = 9199;

String _normalizeDebugPhotoUrl(String url) {
  if (!kDebugMode || url.isEmpty) return url;
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'http' || uri.port != _kStorageEmulatorPort) {
    return url;
  }
  if (uri.host == _kDebugEmulatorStorageHost) return url; // already correct
  return uri.replace(host: _kDebugEmulatorStorageHost).toString();
}

enum VerificationStatus { unsubmitted, pending, approved, rejected }

enum AuthMethod { apple, email, phone }

enum InterestedIn { men, women, everyone }

class AppUser {
  final String uid;
  final String displayName;
  final String email;
  final String phone;
  final int age;
  final DateTime? dob;

  // Identity
  final String gender;
  final String pronouns;
  final String orientation;
  final bool showGender;
  final bool showOrientation;

  // Profile content
  final String bio;
  final List<String> vibeTags;
  final String photoUrl;

  // Discovery prefs
  final String interestedIn; // 'Men' | 'Women' | 'Everyone'
  final Map<String, int> ageRange; // {min, max}

  // Verification
  final bool verified;
  final bool verificationSubmitted;
  final VerificationStatus verificationStatus;

  // Setup
  final bool setupComplete;

  // Currency
  final int pings;
  final DateTime? lastPingRefillAt;
  final DateTime? unlimitedUntil; // set by validatePingPurchase for unlimited_24h SKU

  // Venue / presence
  final String? currentVenueId;
  final String? currentVenueSessionId;
  final bool showOnRadar;

  // Session
  final String? activeChatSessionId;

  // Push
  final List<String> fcmTokens;

  // Referral (OQ-12)
  final String? referralCode;
  final String? referredBy;
  final int referralPingsThisWeek;

  // UI mode
  final String mode; // 'vibes' | 'heat'

  // Meta
  final DateTime? createdAt;
  final AuthMethod authMethod;

  const AppUser({
    required this.uid,
    required this.displayName,
    this.email = '',
    this.phone = '',
    required this.age,
    this.dob,
    required this.gender,
    this.pronouns = 'they/them',
    this.orientation = '',
    this.showGender = false,
    this.showOrientation = false,
    this.bio = '',
    this.vibeTags = const [],
    this.photoUrl = '',
    this.interestedIn = 'Everyone',
    this.ageRange = const {'min': 21, 'max': 35},
    this.verified = false,
    this.verificationSubmitted = false,
    this.verificationStatus = VerificationStatus.unsubmitted,
    this.setupComplete = false,
    this.pings = 10,
    this.lastPingRefillAt,
    this.unlimitedUntil,
    this.currentVenueId,
    this.currentVenueSessionId,
    this.showOnRadar = true,
    this.activeChatSessionId,
    this.fcmTokens = const [],
    this.referralCode,
    this.referredBy,
    this.referralPingsThisWeek = 0,
    this.mode = 'vibes',
    this.createdAt,
    this.authMethod = AuthMethod.email,
  });

  // ── Chat gate ──────────────────────────────────────────
  // Per spec §4.6: chat unlocks immediately on submission,
  // re-locks only if status becomes 'rejected'.
  bool get canChat =>
      verificationSubmitted && verificationStatus != VerificationStatus.rejected;

  bool get hasActiveSession => activeChatSessionId != null;

  /// True while the user has an active unlimited ping pass.
  bool get isUnlimited =>
      unlimitedUntil != null && unlimitedUntil!.isAfter(DateTime.now());

  // ── Firestore serialisation ────────────────────────────

  static VerificationStatus _parseStatus(String? s) {
    switch (s) {
      case 'pending':  return VerificationStatus.pending;
      case 'approved': return VerificationStatus.approved;
      case 'rejected': return VerificationStatus.rejected;
      default:         return VerificationStatus.unsubmitted;
    }
  }

  static AuthMethod _parseAuth(String? s) {
    switch (s) {
      case 'apple': return AuthMethod.apple;
      case 'phone': return AuthMethod.phone;
      default:      return AuthMethod.email;
    }
  }

  factory AppUser.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return AppUser(
      uid: doc.id,
      displayName: d['displayName'] as String? ?? '',
      email: d['email'] as String? ?? '',
      phone: d['phone'] as String? ?? '',
      age: (d['age'] as num?)?.toInt() ?? 18,
      dob: (d['dob'] as Timestamp?)?.toDate(),
      gender: d['gender'] as String? ?? '',
      pronouns: d['pronouns'] as String? ?? 'they/them',
      orientation: d['orientation'] as String? ?? '',
      showGender: d['showGender'] as bool? ?? false,
      showOrientation: d['showOrientation'] as bool? ?? false,
      bio: d['bio'] as String? ?? '',
      vibeTags: List<String>.from(d['vibeTags'] as List? ?? []),
      photoUrl: _normalizeDebugPhotoUrl(d['photoUrl'] as String? ?? ''),
      interestedIn: d['interestedIn'] as String? ?? 'Everyone',
      ageRange: Map<String, int>.from(
        (d['ageRange'] as Map?)?.map((k, v) => MapEntry(k as String, (v as num).toInt()))
          ?? {'min': 21, 'max': 35},
      ),
      verified: d['verified'] as bool? ?? false,
      verificationSubmitted: d['verificationSubmitted'] as bool? ?? false,
      verificationStatus: _parseStatus(d['verificationStatus'] as String?),
      setupComplete: d['setupComplete'] as bool? ?? false,
      pings: (d['pings'] as num?)?.toInt() ?? 0,
      lastPingRefillAt: (d['lastPingRefillAt'] as Timestamp?)?.toDate(),
      unlimitedUntil: (d['unlimitedUntil'] as Timestamp?)?.toDate(),
      currentVenueId: d['currentVenueId'] as String?,
      currentVenueSessionId: d['currentVenueSessionId'] as String?,
      showOnRadar: d['showOnRadar'] as bool? ?? true,
      activeChatSessionId: d['activeChatSessionId'] as String?,
      fcmTokens: List<String>.from(d['fcmTokens'] as List? ?? []),
      referralCode: d['referralCode'] as String?,
      referredBy: d['referredBy'] as String?,
      referralPingsThisWeek: (d['referralPingsThisWeek'] as num?)?.toInt() ?? 0,
      mode: d['mode'] as String? ?? 'vibes',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      authMethod: _parseAuth(d['authMethod'] as String?),
    );
  }

  // Only PROFILE_EDITABLE fields — never use this to write sensitive fields.
  Map<String, dynamic> toProfileUpdate() => {
    'displayName': displayName,
    'bio': bio,
    'vibeTags': vibeTags,
    'pronouns': pronouns,
    'gender': gender,
    'showGender': showGender,
    'orientation': orientation,
    'showOrientation': showOrientation,
    'photoUrl': photoUrl,
    'interestedIn': interestedIn,
    'ageRange': ageRange,
    'showOnRadar': showOnRadar,
    'mode': mode,
  };

  AppUser copyWith({
    String? displayName,
    String? bio,
    List<String>? vibeTags,
    String? pronouns,
    String? gender,
    bool? showGender,
    String? orientation,
    bool? showOrientation,
    String? photoUrl,
    String? interestedIn,
    Map<String, int>? ageRange,
    bool? showOnRadar,
    String? mode,
    List<String>? fcmTokens,
  }) =>
      AppUser(
        uid: uid,
        displayName: displayName ?? this.displayName,
        email: email,
        phone: phone,
        age: age,
        dob: dob,
        gender: gender ?? this.gender,
        pronouns: pronouns ?? this.pronouns,
        orientation: orientation ?? this.orientation,
        showGender: showGender ?? this.showGender,
        showOrientation: showOrientation ?? this.showOrientation,
        bio: bio ?? this.bio,
        vibeTags: vibeTags ?? this.vibeTags,
        photoUrl: photoUrl ?? this.photoUrl,
        interestedIn: interestedIn ?? this.interestedIn,
        ageRange: ageRange ?? this.ageRange,
        verified: verified,
        verificationSubmitted: verificationSubmitted,
        verificationStatus: verificationStatus,
        setupComplete: setupComplete,
        pings: pings,
        lastPingRefillAt: lastPingRefillAt,
        unlimitedUntil: unlimitedUntil,
        currentVenueId: currentVenueId,
        currentVenueSessionId: currentVenueSessionId,
        showOnRadar: showOnRadar ?? this.showOnRadar,
        activeChatSessionId: activeChatSessionId,
        fcmTokens: fcmTokens ?? this.fcmTokens,
        referralCode: referralCode,
        referredBy: referredBy,
        referralPingsThisWeek: referralPingsThisWeek,
        mode: mode ?? this.mode,
        createdAt: createdAt,
        authMethod: authMethod,
      );
}
