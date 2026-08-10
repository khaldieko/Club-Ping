import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_options.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // App Check — production only.
  // In debug mode, a native no-op provider is installed in AppDelegate.swift
  // (iOS) BEFORE Firebase initialises, so the Firebase SDK never contacts the
  // App Check service and no "App not registered" errors occur.
  // The emulator does not enforce App Check so all functionality still works.
  if (!kDebugMode) {
    await FirebaseAppCheck.instance.activate(
      appleProvider: AppleProvider.deviceCheck,
      androidProvider: AndroidProvider.playIntegrity,
    );
    print('🔒 App Check using DeviceCheck provider');
  } else {
    print('🚫 App Check is completely disabled in debug mode');
  }

  // Connect to Firebase Emulator (for physical device testing)
  if (kDebugMode) {
    const String emulatorHost = '192.168.1.70';
    FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
    FirebaseFunctions.instance.useFunctionsEmulator(emulatorHost, 5001);
    await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099, automaticHostMapping: false);
    await FirebaseStorage.instance.useStorageEmulator(emulatorHost, 9199);
    print('✅ Connected to Firebase Emulator at $emulatorHost');
  }

  // Phase 7: Register background message handler before any other FCM call.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Phase 7: Init notification service — fire-and-forget so it doesn't block
  // runApp(). Permission dialog + token registration happen in the background.
  // ignore: unawaited_futures
  NotificationService.instance.init();

  // Suppress the debug error overlay on real device
  ErrorWidget.builder = (FlutterErrorDetails details) => const SizedBox.shrink();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  ));
  runApp(const ProviderScope(child: ClubPingApp()));
}

class ClubPingApp extends StatelessWidget {
  const ClubPingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ClubPing',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      home: const SplashScreen(),
    );
  }
}
