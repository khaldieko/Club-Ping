import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

// ─────────────────────────────────────────────────────────
//  NotificationService — Phase 7
//  Responsibilities:
//    1. Request notification permission from the OS
//    2. Obtain FCM token and register it server-side
//    3. Listen for token refresh and re-register
//    4. Remove token on logout
//    5. Handle foreground message display
//    6. Expose the deep-link stream so UI can react
//
//  Background message handler MUST be a top-level function
//  (see bottom of this file) and registered in main.dart.
// ─────────────────────────────────────────────────────────

/// Top-level background message handler (required by FCM).
/// Keep this light — no UI, no Riverpod access.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase is already initialised when this runs.
  // Heavy lifting happens in the foreground handler / deep-link routing.
  debugPrint('[FCM] Background message: ${message.messageId}');
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  // ── Init ────────────────────────────────────────────────

  /// Call once from main.dart AFTER Firebase.initializeApp().
  Future<void> init() async {
    // 1. Request permission (iOS + macOS; Android 13+ shows a dialog too)
    final settings = await _fcm.requestPermission(
      alert:         true,
      badge:         true,
      sound:         true,
      announcement:  false,
      carPlay:       false,
      criticalAlert: false,
      provisional:   false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      await _registerCurrentToken();
    }

    // 2. Re-register on token refresh
    _fcm.onTokenRefresh.listen((newToken) async {
      await _upsertToken(newToken);
    });

    // 3. Handle messages that arrive while app is in foreground
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // 4. Handle notification tap when app was in background (not terminated)
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationOpen);

    // 5. Check for initial message (app launched from a notification tap)
    final initial = await _fcm.getInitialMessage();
    if (initial != null) {
      _handleNotificationOpen(initial);
    }
  }

  // ── Token management ────────────────────────────────────

  Future<void> _registerCurrentToken() async {
    try {
      final token = await _fcm.getToken();
      if (token != null) await _upsertToken(token);
    } catch (e) {
      debugPrint('[FCM] Failed to get token: $e');
    }
  }

  Future<void> _upsertToken(String token) async {
    try {
      await _functions
          .httpsCallable('registerFcmToken')
          .call({'token': token, 'action': 'add'});
      debugPrint('[FCM] Token registered.');
    } catch (e) {
      debugPrint('[FCM] Token registration failed: $e');
    }
  }

  /// Call on sign-out so this device stops receiving pushes.
  Future<void> removeToken() async {
    try {
      final token = await _fcm.getToken();
      if (token == null) return;
      await _functions
          .httpsCallable('registerFcmToken')
          .call({'token': token, 'action': 'remove'});
      debugPrint('[FCM] Token removed.');
    } catch (e) {
      debugPrint('[FCM] Token removal failed: $e');
    }
  }

  // ── Message handlers ────────────────────────────────────

  /// Called when a push arrives while the app is open.
  /// FCM on Android does NOT auto-display a heads-up notification for
  /// data-only messages, so we handle routing manually.
  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('[FCM] Foreground message: ${message.data}');
    final deepLink = message.data['deepLink'] as String?;
    if (deepLink != null) {
      _pendingDeepLink = deepLink;
      _deepLinkController?.call(deepLink);
    }
  }

  /// Called when the user taps a notification (background → foreground).
  void _handleNotificationOpen(RemoteMessage message) {
    debugPrint('[FCM] Notification opened: ${message.data}');
    final deepLink = message.data['deepLink'] as String?;
    if (deepLink != null) {
      _pendingDeepLink = deepLink;
      _deepLinkController?.call(deepLink);
    }
  }

  // ── Deep link plumbing ──────────────────────────────────

  String? _pendingDeepLink;
  void Function(String)? _deepLinkController;

  /// Register a callback that fires whenever a push-driven deep link arrives.
  /// The callback is also invoked immediately if there is a pending link.
  void setDeepLinkHandler(void Function(String deepLink) handler) {
    _deepLinkController = handler;
    if (_pendingDeepLink != null) {
      handler(_pendingDeepLink!);
      _pendingDeepLink = null;
    }
  }

  void clearDeepLinkHandler() {
    _deepLinkController = null;
  }
}
