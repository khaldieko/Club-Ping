// FILE: lib/screens/splash_screen.dart
// Splash Screen v5.5 — "The Velvet Rope Entrance"
// screenSeed=3: electric entrance personality, violet-blue tint.
// Signature: slow-rising golden velvet rope particles along the bottom.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'signup_screen.dart';
import 'main_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _uiCtrl;
  late Animation<double> _logoFade, _btnFade;
  late Animation<Offset> _logoSlide;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark));
    _uiCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
      ..forward();
    _logoFade  = CurvedAnimation(parent: _uiCtrl,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOut));
    _logoSlide = Tween<Offset>(begin: const Offset(0, 0.32), end: Offset.zero)
        .animate(CurvedAnimation(parent: _uiCtrl,
            curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic)));
    _btnFade = CurvedAnimation(parent: _uiCtrl,
        curve: const Interval(0.5, 1.0, curve: Curves.easeOut));
  }
  @override void dispose() { _uiCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A0B32),
      body: AnimatedClubBackground(
        showFullScene: true,
        screenSeed: 3, // entrance
        child: SafeArea(child: Column(children: [
          const Spacer(flex: 2),
          SlideTransition(position: _logoSlide,
            child: FadeTransition(opacity: _logoFade,
              child: Column(children: [
                const NeonLogo(fontSize: 56),
                const SizedBox(height: 12),
                Text('PROXIMITY · CONNECTION · TONIGHT',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 10, letterSpacing: 4.5,
                    color: Colors.white.withOpacity(0.35),
                    fontWeight: FontWeight.w600)),
                const SizedBox(height: 24),
                const VenuePill(),
              ]))),
          const Spacer(flex: 3),
          FadeTransition(opacity: _btnFade,
            child: Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
              child: Column(children: [
                GradientButton(
                  label: 'Enter the Club',
                  onPressed: () => Navigator.push(context, PageRouteBuilder(
                    pageBuilder: (_, a, __) => const SignupScreen(),
                    transitionsBuilder: (_, a, __, child) =>
                        FadeTransition(opacity: a, child: child),
                    transitionDuration: const Duration(milliseconds: 400))),
                  gradient: const LinearGradient(
                    colors: [AppColors.cyan, AppColors.magenta, AppColors.violet],
                    begin: Alignment.centerLeft, end: Alignment.centerRight),
                  glowColor: AppColors.cyan),
                const SizedBox(height: 14),
                GhostButton(
                  label: 'Already a member? Log in',
                  onPressed: () => Navigator.pushReplacement(context, PageRouteBuilder(
                    pageBuilder: (_, a, __) => const MainShell(),
                    transitionsBuilder: (_, a, __, child) =>
                        FadeTransition(opacity: a, child: child),
                    transitionDuration: const Duration(milliseconds: 500)))),
                const SizedBox(height: 14),
                Text('By continuing you agree to our Terms & Privacy',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 11, color: Colors.white.withOpacity(0.22))),
              ]))),
          const SizedBox(height: 36),
        ])),
      ),
    );
  }
}
