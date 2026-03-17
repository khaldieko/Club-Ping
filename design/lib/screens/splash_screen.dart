import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'signup_screen.dart';
import 'main_shell.dart';

// ─────────────────────────────────────────────────────────
//  SPLASH SCREEN v3
//  Full animated club scene via AnimatedClubBackground.
//  showFullScene: true → PAR lights, lasers, mirror ball.
// ─────────────────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _uiCtrl;
  late Animation<double> _logoFade;
  late Animation<Offset> _logoSlide;
  late Animation<double> _btnFade;

  @override
  void initState() {
    super.initState();
    _uiCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
    _logoFade = CurvedAnimation(parent: _uiCtrl, curve: const Interval(0.0, 0.55, curve: Curves.easeOut));
    _logoSlide = Tween<Offset>(begin: const Offset(0, 0.28), end: Offset.zero)
        .animate(CurvedAnimation(parent: _uiCtrl, curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic)));
    _btnFade = CurvedAnimation(parent: _uiCtrl, curve: const Interval(0.45, 1.0, curve: Curves.easeOut));
  }

  @override
  void dispose() { _uiCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      // AnimatedClubBackground handles ALL the scene drawing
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
                  const NeonLogo(fontSize: 54),
                  const SizedBox(height: 11),
                  Text('PROXIMITY · CONNECTION · TONIGHT',
                    style: GoogleFonts.outfit(
                      fontSize: 10, letterSpacing: 4,
                      color: Colors.white.withOpacity(0.38), fontWeight: FontWeight.w500)),
                  const SizedBox(height: 22),
                  const VenuePill(),
                ]),
              ),
            ),

            const Spacer(flex: 3),

            // ── Buttons
            FadeTransition(
              opacity: _btnFade,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                child: Column(children: [
                  GradientButton(
                    label: 'Create Profile',
                    onPressed: () => Navigator.push(context,
                        PageRouteBuilder(
                          pageBuilder: (_, a, __) => const SignupScreen(),
                          transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
                          transitionDuration: const Duration(milliseconds: 350),
                        )),
                  ),
                  const SizedBox(height: 13),
                  GhostButton(
                    label: 'Already have an account? Log in',
                    onPressed: () => Navigator.pushReplacement(context,
                        PageRouteBuilder(
                          pageBuilder: (_, a, __) => const MainShell(),
                          transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
                          transitionDuration: const Duration(milliseconds: 400),
                        )),
                  ),
                  const SizedBox(height: 14),
                  Text('By continuing you agree to our Terms & Privacy',
                    style: GoogleFonts.dmSans(fontSize: 11, color: Colors.white.withOpacity(0.25))),
                ]),
              ),
            ),

            const SizedBox(height: 36),
          ]),
        ),
      ),
    );
  }
}
