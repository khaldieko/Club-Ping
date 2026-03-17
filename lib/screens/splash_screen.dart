import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../painters/club_painters.dart';
import '../widgets/widgets.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'signup_flow.dart';

// ─────────────────────────────────────────────────────────────
//  SPLASH SCREEN — full club scene, first screen on app open
//  Checks auth state after animation, routes accordingly.
// ─────────────────────────────────────────────────────────────

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _uiCtrl;
  late Animation<double> _logoFade;
  late Animation<Offset> _logoSlide;
  late Animation<double> _btnFade;

  // null = still checking, true = logged in, false = logged out
  bool? _isLoggedIn;

  @override
  void initState() {
    super.initState();

    _uiCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..forward();

    _logoFade = CurvedAnimation(
        parent: _uiCtrl,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOut));
    _logoSlide = Tween<Offset>(
            begin: const Offset(0, 0.28), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _uiCtrl,
            curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic)));
    _btnFade = CurvedAnimation(
        parent: _uiCtrl,
        curve: const Interval(0.55, 1.0, curve: Curves.easeOut));

    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Wait for the splash animation to mostly complete before routing
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoggedIn = false);
      return;
    }

    // Email user who hasn't verified → sign out, show buttons
    if (!user.emailVerified &&
        user.providerData.any((p) => p.providerId == 'password')) {
      await FirebaseAuth.instance.signOut();
      if (mounted) setState(() => _isLoggedIn = false);
      return;
    }

    // Check if profile is complete
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (!mounted) return;

      if (doc.data()?['setupComplete'] == true) {
        // Fully set up → go to home, replacing splash
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (_, a, __) => const HomeScreen(),
            transitionsBuilder: (_, a, __, child) =>
                FadeTransition(opacity: a, child: child),
            transitionDuration: const Duration(milliseconds: 500),
          ),
        );
      } else {
        // Logged in but profile incomplete → continue signup
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (_, a, __) =>
                const SignupFlow(skipToProfile: true),
            transitionsBuilder: (_, a, __, child) =>
                FadeTransition(opacity: a, child: child),
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _isLoggedIn = false);
    }
  }

  @override
  void dispose() {
    _uiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    // Scale factors: 1.0 at 844pt (iPhone 14), smaller on shorter screens
    final scale  = (h / 844).clamp(0.75, 1.15);
    final logoSz = 54.0 * scale;

    return Scaffold(
      backgroundColor: Colors.black,
      body: AnimatedClubBackground(
        showFullScene: true,
        child: SafeArea(
          child: Column(children: [
            const Spacer(flex: 2),

            // ── Logo section
            SlideTransition(
              position: _logoSlide,
              child: FadeTransition(
                opacity: _logoFade,
                child: Column(children: [
                  NeonLogo(fontSize: logoSz),
                  SizedBox(height: 11 * scale),
                  Text(
                    'PROXIMITY · CONNECTION · TONIGHT',
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      letterSpacing: 4,
                      color: Colors.white.withValues(alpha: 0.38),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 22 * scale),
                  const VenuePill(),
                ]),
              ),
            ),

            const Spacer(flex: 3),

            // ── Buttons (only shown when not logged in)
            FadeTransition(
              opacity: _btnFade,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                child: _isLoggedIn == false
                    ? Column(children: [
                        GradientButton(
                          label: 'Create Profile',
                          onPressed: () => Navigator.push(
                            context,
                            PageRouteBuilder(
                              pageBuilder: (_, a, __) => const SignupFlow(),
                              transitionsBuilder: (_, a, __, child) =>
                                  FadeTransition(opacity: a, child: child),
                              transitionDuration:
                                  const Duration(milliseconds: 350),
                            ),
                          ),
                        ),
                        const SizedBox(height: 13),
                        GhostButton(
                          label: 'Already have an account? Log in',
                          onPressed: () => Navigator.push(
                            context,
                            PageRouteBuilder(
                              pageBuilder: (_, a, __) =>
                                  const LoginScreen(),
                              transitionsBuilder: (_, a, __, child) =>
                                  FadeTransition(opacity: a, child: child),
                              transitionDuration:
                                  const Duration(milliseconds: 350),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'By continuing you agree to our Terms & Privacy',
                          style: GoogleFonts.dmSans(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ])
                    // Still checking auth — show nothing (animation plays)
                    : const SizedBox.shrink(),
              ),
            ),

            const SizedBox(height: 36),
          ]),
        ),
      ),
    );
  }
}
