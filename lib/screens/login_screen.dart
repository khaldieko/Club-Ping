import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'main_shell.dart';
import 'signup_flow.dart';

// ─────────────────────────────────────────────────────────────
//  LOGIN SCREEN — 3 method cards: Apple · Email · Phone (soon)
// ─────────────────────────────────────────────────────────────

enum _LoginMethod { none, email }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  _LoginMethod _expanded = _LoginMethod.none;

  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool  _obscure       = true;
  bool  _emailLoading  = false;
  bool  _appleLoading  = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // ── Email login ───────────────────────────────────────────
  Future<void> _login() async {
    final email    = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();
    if (email.isEmpty || password.isEmpty) return;

    setState(() { _emailLoading = true; _error = null; });
    try {
      final cred = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);
      final user = cred.user!;
      // Skip email-verification gate in debug builds (emulator accounts aren't verified).
      if (!kDebugMode && !user.emailVerified) {
        await FirebaseAuth.instance.signOut();
        setState(() => _error =
            'Email not verified. Check your inbox and tap the link, then try again.');
        return;
      }
      await _afterAuth(cred);
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _authMsg(e));
    } catch (e) {
      setState(() => _error = 'Login failed. Try again.');
    } finally {
      if (mounted) setState(() => _emailLoading = false);
    }
  }

  // ── Apple login ────────────────────────────────────────────
  Future<void> _loginWithApple() async {
    setState(() { _appleLoading = true; _error = null; });
    try {
      final nonce       = _generateNonce();
      final hashedNonce = _sha256of(nonce);

      final apple = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );

      final oauthCred = OAuthProvider('apple.com').credential(
        idToken: apple.identityToken,
        rawNonce: nonce,
      );

      final cred = await FirebaseAuth.instance.signInWithCredential(oauthCred);
      await _afterAuth(cred);
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code != AuthorizationErrorCode.canceled) {
        setState(() => _error = 'Apple Sign In failed. Try again.');
      }
      setState(() => _appleLoading = false);
    } on FirebaseAuthException catch (e) {
      setState(() { _appleLoading = false; _error = _authMsg(e); });
    } catch (e) {
      setState(() { _appleLoading = false; _error = 'Sign in failed. Try again.'; });
    }
  }

  Future<void> _afterAuth(UserCredential cred) async {
    final user = cred.user!;
    if (!mounted) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users').doc(user.uid).get();
      if (!mounted) return;

      final data = doc.exists ? (doc.data() ?? <String, dynamic>{}) : <String, dynamic>{};
      final isSetupComplete = data['setupComplete'] == true;
      final hasDisplayName  = (data['displayName'] as String?)?.isNotEmpty == true;
      // Route to MainShell only for fully set-up accounts.
      // Debug mode also accepts a displayName as proof of completion.
      final goToShell = doc.exists && (isSetupComplete || (kDebugMode && hasDisplayName));

      if (goToShell) {
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            PageRouteBuilder(
              pageBuilder: (_, a, __) => const MainShell(),
              transitionsBuilder: (_, a, __, child) =>
                  FadeTransition(opacity: a, child: child),
              transitionDuration: const Duration(milliseconds: 400),
            ),
            (route) => false,
          );
        }
      } else {
        // Account exists but setup is incomplete — sign out and show error.
        // The user should complete signup via the "Create Account" flow.
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          setState(() {
            _emailLoading = false;
            _appleLoading = false;
            _error = 'This account has not been set up yet. '
                'Please use "Create Account" to complete your profile.';
          });
        }
      }
    } catch (_) {
      // Sign out on unexpected error to avoid stuck auth state.
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        setState(() {
          _emailLoading = false;
          _appleLoading = false;
          _error = 'Something went wrong. Please try again.';
        });
      }
    }
  }

  String _authMsg(FirebaseAuthException e) => switch (e.code) {
    'user-not-found'         => 'No account with that email. Create one first.',
    'wrong-password'         => 'Incorrect password.',
    'invalid-credential'     => 'Incorrect email or password.',
    'invalid-email'          => 'Invalid email address.',
    'user-disabled'          => 'This account has been disabled.',
    'too-many-requests'      => 'Too many attempts. Please wait and try again.',
    'network-request-failed' => 'Network error. Check your connection.',
    _                        => 'Error (${e.code}). Try again.',
  };

  String _generateNonce([int length = 32]) {
    const chars =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final rng = Random.secure();
    return List.generate(length, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  String _sha256of(String input) =>
      sha256.convert(utf8.encode(input)).toString();

  // ── Build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final scale = (h / 844).clamp(0.8, 1.1);

    // AnimatedClubBackground is a Stack with StackFit.loose, which gives its
    // non-positioned children loose height constraints — meaning a bare
    // SingleChildScrollView sizes to its content and never creates a scrollable
    // overflow.  Wrapping in Column → Expanded forces a TIGHT height constraint,
    // so the scroll view has a real bounded viewport that shrinks correctly when
    // resizeToAvoidBottomInset: true collapses the Scaffold body for the keyboard.
    return Scaffold(
      backgroundColor: AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: AnimatedClubBackground(
        showFullScene: false,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(24, 16 * scale, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                // Back
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 42, height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border2),
                      boxShadow: cardShadow,
                    ),
                    child: const Icon(Icons.chevron_left_rounded,
                        color: AppColors.t2, size: 26),
                  ),
                ),
                SizedBox(height: 32 * scale),

                Text('Welcome\nback',
                    style: GoogleFonts.nunito(
                        color: AppColors.t1,
                        fontSize: 34 * scale,
                        fontWeight: FontWeight.w800,
                        height: 1.2)),
                SizedBox(height: 8 * scale),
                Text('How do you want to log in?',
                    style: GoogleFonts.nunito(
                        color: AppColors.t2, fontSize: 15, height: 1.5)),
                SizedBox(height: 32 * scale),

                // Error banner
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.nope.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppColors.nope.withValues(alpha: 0.25)),
                    ),
                    child: Text(_error!,
                        style: GoogleFonts.nunito(
                            color: AppColors.nope, fontSize: 13)),
                  ),
                  const SizedBox(height: 20),
                ],

                // ── Apple card (iOS only)
                if (Platform.isIOS) ...[
                  _MethodCard(
                    icon: Icons.apple,
                    label: 'Continue with Apple',
                    subtitle: 'Sign in using your Apple ID',
                    loading: _appleLoading,
                    onTap: (_appleLoading || _emailLoading) ? null : _loginWithApple,
                  ),
                  const SizedBox(height: 12),
                ],

                // ── Email card (expandable)
                _EmailCard(
                  expanded: _expanded == _LoginMethod.email,
                  onTap: () => setState(() {
                    _expanded = _expanded == _LoginMethod.email
                        ? _LoginMethod.none
                        : _LoginMethod.email;
                    _error = null;
                  }),
                  emailCtrl: _emailCtrl,
                  passwordCtrl: _passwordCtrl,
                  obscure: _obscure,
                  onToggleObscure: () => setState(() => _obscure = !_obscure),
                  onLogin: _emailLoading ? null : _login,
                  loading: _emailLoading,
                ),
                const SizedBox(height: 12),

                // ── Phone card (coming soon)
                const _MethodCard(
                  icon: Icons.phone_outlined,
                  label: 'Continue with Phone',
                  subtitle: 'Coming soon',
                  disabled: true,
                  onTap: null,
                ),

                const SizedBox(height: 36),

                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.pushReplacement(context,
                        MaterialPageRoute(
                            builder: (_) => const SignupFlow())),
                    child: Text(
                      "Don't have an account? Create one",
                      style: GoogleFonts.nunito(
                        color: AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Method card ───────────────────────────────────────────────
class _MethodCard extends StatelessWidget {
  final IconData icon;
  final String   label;
  final String   subtitle;
  final bool     disabled;
  final bool     loading;
  final VoidCallback? onTap;

  const _MethodCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    this.disabled = false,
    this.loading  = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: disabled ? 0.38 : 1.0,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border2),
            boxShadow: cardShadow,
          ),
          child: Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: AppColors.cardHigh,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: loading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                          color: AppColors.primary, strokeWidth: 2))
                  : Icon(icon, color: AppColors.t1, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: GoogleFonts.nunito(
                          color: AppColors.t1,
                          fontSize: 15,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: GoogleFonts.nunito(
                          color: AppColors.t3, fontSize: 12)),
                ],
              ),
            ),
            if (!disabled)
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.t3, size: 20),
          ]),
        ),
      ),
    );
  }
}

// ── Email expandable card ─────────────────────────────────────
class _EmailCard extends StatelessWidget {
  final bool expanded;
  final VoidCallback onTap;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final bool obscure;
  final VoidCallback onToggleObscure;
  final VoidCallback? onLogin;
  final bool loading;

  const _EmailCard({
    required this.expanded,
    required this.onTap,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.obscure,
    required this.onToggleObscure,
    required this.onLogin,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: expanded ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: expanded ? AppColors.primary : AppColors.border2,
              width: expanded ? 1.5 : 1),
          boxShadow: expanded
              ? neonGlow(AppColors.primary, intensity: 0.15)
              : cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            GestureDetector(
              onTap: onTap,
              child: Row(children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.cardHigh,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(Icons.email_outlined,
                      color: AppColors.t1, size: 22),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Continue with Email',
                          style: GoogleFonts.nunito(
                              color: AppColors.t1,
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text('Use email and password',
                          style: GoogleFonts.nunito(
                              color: AppColors.t3, fontSize: 12)),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: expanded ? 0.25 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: const Icon(Icons.chevron_right_rounded,
                      color: AppColors.t3, size: 20),
                ),
              ]),
            ),

            // Expandable fields
            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeInOut,
              child: expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        AppTextField(
                          label: 'Email',
                          hint: 'you@example.com',
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Password',
                          hint: 'Enter your password',
                          controller: passwordCtrl,
                          obscureText: obscure,
                          suffixIcon: GestureDetector(
                            onTap: onToggleObscure,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Icon(
                                obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppColors.t3, size: 20,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        loading
                            ? const Center(
                                child: CircularProgressIndicator(
                                    color: AppColors.primary, strokeWidth: 2))
                            : GradientButton(
                                label: 'Log In',
                                onPressed: onLogin ?? () {},
                              ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
