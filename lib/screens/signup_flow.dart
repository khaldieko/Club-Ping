import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import '../models/models.dart';
import 'main_shell.dart';
import 'login_screen.dart';
import 'splash_screen.dart';

// ─────────────────────────────────────────────────────────────
//  SIGNUP FLOW — auth method → verify → profile → success
// ─────────────────────────────────────────────────────────────

enum _AuthMethod { apple, email, phone }

enum _FlowStep { methodPick, credEntry, otpEntry, nameAge, photo, genderPref, tags, success }

class SignupFlow extends StatefulWidget {
  final bool skipToProfile;
  const SignupFlow({super.key, this.skipToProfile = false});

  @override
  State<SignupFlow> createState() => _SignupFlowState();
}

class _SignupFlowState extends State<SignupFlow> {
  late _FlowStep _step;
  _AuthMethod _method = _AuthMethod.email;

  @override
  void initState() {
    super.initState();
    _step = widget.skipToProfile ? _FlowStep.nameAge : _FlowStep.methodPick;
  }

  // Email creds

  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;

  // Phone creds
  final _phoneCtrl = TextEditingController();
  String? _verificationId;
  final _otpCtrl = TextEditingController();

  // Profile
  final _nameCtrl    = TextEditingController();
  final _ageCtrl     = TextEditingController();
  String _gender     = '';
  String _interestedIn = '';
  File?  _photo;
  final Set<String> _tags = {};

  bool    _loading = false;
  String? _error;
  bool    _emailAlreadyExists = false;

  // ── Progress (1-5 visible) ─────────────────────────────────
  int get _progressStep {
    switch (_step) {
      case _FlowStep.methodPick:
      case _FlowStep.credEntry:
      case _FlowStep.otpEntry:
        return 1;
      case _FlowStep.nameAge:    return 2;
      case _FlowStep.photo:      return 3;
      case _FlowStep.genderPref: return 4;
      case _FlowStep.tags:       return 5;
      case _FlowStep.success:    return 5;
    }
  }

  bool get _showHeader => _step != _FlowStep.methodPick && _step != _FlowStep.success;

  // ── Navigation ─────────────────────────────────────────────
  void _goTo(_FlowStep s) => setState(() { _step = s; _error = null; });

  void _back() {
    switch (_step) {
      case _FlowStep.methodPick:  Navigator.pop(context);
      case _FlowStep.credEntry:   _goTo(_FlowStep.methodPick);
      case _FlowStep.otpEntry:    _goTo(_FlowStep.credEntry);
      case _FlowStep.nameAge:
        if (widget.skipToProfile) {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            // Route stack was cleared — go to splash, never back into the app
            Navigator.pushAndRemoveUntil(
              context,
              PageRouteBuilder(
                pageBuilder: (_, a, __) => const SplashScreen(),
                transitionsBuilder: (_, a, __, child) =>
                    FadeTransition(opacity: a, child: child),
                transitionDuration: const Duration(milliseconds: 400),
              ),
              (route) => false,
            );
          }
        } else {
          _goTo(_FlowStep.methodPick);
        }
      case _FlowStep.photo:       _goTo(_FlowStep.nameAge);
      case _FlowStep.genderPref:  _goTo(_FlowStep.photo);
      case _FlowStep.tags:        _goTo(_FlowStep.genderPref);
      case _FlowStep.success:     break;
    }
  }

  // ── Setters called by step widgets ────────────────────────
  void setGender(String g)       => setState(() { _gender = g; _error = null; });
  void setInterestedIn(String v) => setState(() { _interestedIn = v; _error = null; });
  void setError(String? msg)     => setState(() => _error = msg);
  void toggleObscure()        => setState(() => _obscure = !_obscure);
  void setPhoto(File? f)      => setState(() { _photo = f; _error = null; });
  void toggleTag(String tag)  => setState(() {
    if (_tags.contains(tag)) {
      _tags.remove(tag);
    } else if (_tags.length < 5) {
      _tags.add(tag);
    }
  });

  void _next2() {
    final name    = _nameCtrl.text.trim();
    final ageText = _ageCtrl.text.trim();
    final age     = int.tryParse(ageText) ?? 0;
    if (name.isEmpty)               { setState(() => _error = 'Please enter your first name.'); return; }
    if (ageText.isEmpty || age == 0) { setState(() => _error = 'Please enter your age.'); return; }
    if (age < 18)                   { setState(() => _error = 'You must be 18 or older to join.'); return; }
    if (_gender.isEmpty)            { setState(() => _error = 'Please select your gender.'); return; }
    _goTo(_FlowStep.photo);
  }

  // ── Apple Sign In ──────────────────────────────────────────
  Future<void> _signInWithApple() async {
    setState(() { _loading = true; _error = null; });
    try {
      final rawNonce    = _generateNonce();
      final hashedNonce = _sha256ofString(rawNonce);

      final apple = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );

      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken:  apple.identityToken,
        rawNonce: rawNonce,
      );

      final userCred = await FirebaseAuth.instance
          .signInWithCredential(oauthCredential);

      await _afterAuth(userCred);
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code != AuthorizationErrorCode.canceled) {
        setState(() => _error = 'Apple Sign In failed. Try again.');
      }
      setState(() => _loading = false);
    } on FirebaseAuthException catch (e) {
      setState(() { _loading = false; _error = _authError(e); });
    } catch (e) {
      setState(() { _loading = false; _error = 'Sign in failed: $e'; });
    }
  }

  // ── Email: validate credentials (account is created at the final step) ────
  Future<void> _createEmailAccount() async {
    final email    = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();
    if (email.isEmpty)        { setState(() => _error = 'Enter your email.'); return; }
    if (!email.contains('@')) { setState(() => _error = 'Enter a valid email address.'); return; }
    if (password.isEmpty)     { setState(() => _error = 'Enter a password.'); return; }
    if (password.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters.');
      return;
    }
    // Credentials stored in state — Firebase Auth account is created at
    // the end of the flow to avoid leaving orphan accounts on abandonment.
    setState(() { _error = null; _emailAlreadyExists = false; });
    _goTo(_FlowStep.nameAge);
  }

  // ── Email: check verified ──────────────────────────────────
  Future<void> _checkEmailVerified() async {
    setState(() { _loading = true; _error = null; });
    try {
      await FirebaseAuth.instance.currentUser!.reload();
      final user = FirebaseAuth.instance.currentUser!;
      if (user.emailVerified) {
        _goTo(_FlowStep.nameAge);
      } else {
        setState(() => _error =
            'Email not verified yet. Check your inbox and tap the link.');
      }
    } catch (_) {
      setState(() => _error = 'Could not check verification. Try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resendVerificationEmail() async {
    try {
      await FirebaseAuth.instance.currentUser!.sendEmailVerification();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Verification email resent!',
              style: GoogleFonts.nunito()),
          backgroundColor: AppColors.primary,
        ));
      }
    } catch (_) {}
  }

  // ── Phone: sign up bypassed — use anonymous auth + store phone ────
  Future<void> _sendPhoneOtp() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.isEmpty) {
      setState(() => _error = 'Enter your phone number.');
      return;
    }

    setState(() { _loading = true; _error = null; });
    try {
      await FirebaseAuth.instance.signInAnonymously();
      // Phone stored in state for Firestore save in _finish()
      if (mounted) _goTo(_FlowStep.nameAge);
    } catch (e) {
      setState(() => _error = 'Could not proceed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Phone: verify OTP ──────────────────────────────────────
  Future<void> _verifyPhoneOtp() async {
    final code = _otpCtrl.text.trim();
    if (code.length < 6) {
      setState(() => _error = 'Enter the 6-digit code.');
      return;
    }
    if (_verificationId == null) {
      setState(() => _error = 'Session expired. Go back and try again.');
      return;
    }

    setState(() { _loading = true; _error = null; });
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: code,
      );
      final userCred =
          await FirebaseAuth.instance.signInWithCredential(credential);
      await _afterAuth(userCred);
    } on FirebaseAuthException catch (e) {
      setState(() { _loading = false; _error = _authError(e); });
    }
  }

  // ── After successful auth ──────────────────────────────────
  Future<void> _afterAuth(UserCredential userCred) async {
    final user  = userCred.user!;
    final isNew = userCred.additionalUserInfo?.isNewUser ?? true;

    if (!isNew) {
      // Existing user — check if they finished profile setup
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists && doc.data()?['setupComplete'] == true) {
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const MainShell()),
            (r) => false,
          );
        }
        return;
      }
    }
    // New user OR incomplete profile — continue setup
    if (mounted) {
      setState(() { _loading = false; });
      _goTo(_FlowStep.nameAge);
    }
  }

  // ── Finish: create account (email) + save profile ─────────
  Future<void> _finish() async {
    // For email method: the Firebase Auth account hasn't been created yet.
    // Create it now, at the very end, so no orphan accounts are left if the
    // user abandoned the flow before reaching this step.
    // IMPORTANT: Always sign out any lingering previous session first —
    // if we skip createUserWithEmailAndPassword because currentUser != null
    // we'd write the new user's profile into the old user's document.
    if (_method == _AuthMethod.email) {
      setState(() { _loading = true; _error = null; _emailAlreadyExists = false; });
      if (FirebaseAuth.instance.currentUser != null) {
        await FirebaseAuth.instance.signOut();
      }
      try {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text.trim(),
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          setState(() {
            _loading = false;
            _emailAlreadyExists = true;
            _error = 'That email is already registered. Try logging in instead.';
          });
        } else {
          setState(() { _loading = false; _error = _authError(e); });
        }
        return;
      } catch (e) {
        setState(() { _loading = false; _error = 'Could not create account. Try again.'; });
        return;
      }
      if (mounted) setState(() => _loading = false);
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _error = 'Sign in failed. Please try again.');
      return;
    }

    // Capture values before any async gap
    final name         = _nameCtrl.text.trim();
    final displayName  = name.isNotEmpty ? name : 'User';
    final photo        = _photo;
    final age          = int.tryParse(_ageCtrl.text.trim()) ?? 0;
    final gender       = _gender;
    final interestedIn = _interestedIn;
    final tags         = _tags.toList();
    final method       = _method;

    // Phase 1: write the core user document NOW (no photo yet) and update
    // the Auth display name. This must complete before the success screen so
    // that currentUserProvider has real data the moment the user taps
    // "Start Discovering".
    setState(() { _loading = true; _error = null; });
    try {
      await user.updateDisplayName(displayName);

      // Write all fields except photoUrl — we'll fill that in Phase 2.
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'uid':             user.uid,
        'displayName':     displayName,
        'email':           user.email       ?? '',
        'phone':           user.phoneNumber ?? '',
        'age':             age,
        'gender':          gender,
        'pronouns':        'they/them',
        'bio':             '',
        'showGender':      false,
        'orientation':     '',
        'showOrientation': false,
        'interestedIn':    interestedIn,
        'ageRange':        {'min': 21, 'max': 35},
        'vibeTags':        tags,
        'photoUrl':        '',   // filled by Phase 2 once upload completes
        'setupComplete':   true,
        'showOnRadar':     true,
        'fcmTokens':       [],
        'mode':            'vibes',
        'authMethod':      method.name,
        'createdAt':       FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      setState(() { _loading = false; _error = 'Could not save your profile. Try again.'; });
      return;
    }

    // Navigate to success — core data is guaranteed to be in Firestore now.
    if (mounted) setState(() => _loading = false);
    _goTo(_FlowStep.success);

    // Phase 2: upload the photo in the background and patch photoUrl.
    // currentUserProvider will push the update automatically via its
    // real-time Firestore stream.
    if (photo != null) {
      () async {
        try {
          final ref = FirebaseStorage.instance
              .ref('profiles/${user.uid}/photo.jpg');
          await ref.putFile(photo);
          final photoUrl = await ref.getDownloadURL();
          await user.updatePhotoURL(photoUrl);
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .update({'photoUrl': photoUrl});
        } catch (e) {
          // Photo upload failed — profile is still usable without a photo.
          if (kDebugMode) debugPrint('[SignupFlow] Photo upload failed: $e');
        }
      }();
    }
  }

  // ── Error messages ─────────────────────────────────────────
  String _authError(FirebaseAuthException e) => switch (e.code) {
    'email-already-in-use' =>
        'That email is already registered. Try logging in instead.',
    'invalid-email'        => 'Invalid email address.',
    'weak-password'        => 'Password must be at least 6 characters.',
    'operation-not-allowed'    =>
        'This sign-in method is not enabled. Contact support.',
    'credential-already-in-use' ||
    'account-exists-with-different-credential' =>
        'This ID is already linked to an account. Try logging in instead.',
    'invalid-phone-number'     =>
        'Invalid phone number. Include country code (e.g. +1...).',
    'invalid-verification-code' =>
        'Incorrect code. Check your SMS and try again.',
    'session-expired'          =>
        'Code expired. Go back and request a new one.',
    'too-many-requests'        =>
        'Too many attempts. Please wait a moment and try again.',
    'network-request-failed'   => 'Network error. Check your connection.',
    _                          => 'Error (${e.code}). Try again.',
  };

  // ── Apple nonce helpers ────────────────────────────────────
  String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final rng = Random.secure();
    return List.generate(
        length, (_) => charset[rng.nextInt(charset.length)]).join();
  }

  String _sha256ofString(String input) {
    final bytes  = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // ── Build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      resizeToAvoidBottomInset: true,
      body: AnimatedClubBackground(
        showFullScene: false,
        child: SafeArea(
        child: Column(
          children: [
            if (_showHeader) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _back,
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
                    const SizedBox(width: 14),
                    Expanded(
                      child: SignupProgressBar(
                        currentStep: _progressStep,
                        totalSteps: 5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
            ],

            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.05, 0),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: _buildStep(),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case _FlowStep.methodPick: return _MethodPicker(state: this);
      case _FlowStep.credEntry:
        return switch (_method) {
          _AuthMethod.email => _EmailCredStep(state: this),
          _AuthMethod.phone => _PhoneCredStep(state: this),
          _AuthMethod.apple => _MethodPicker(state: this), // shouldn't hit
        };
      case _FlowStep.otpEntry:
        return switch (_method) {
          _AuthMethod.phone => _PhoneOtpStep(state: this),
          _AuthMethod.email => _EmailVerifyStep(state: this),
          _AuthMethod.apple => _MethodPicker(state: this),
        };
      case _FlowStep.nameAge:    return _Step2(state: this);
      case _FlowStep.photo:      return _Step3(state: this);
      case _FlowStep.genderPref: return _GenderPrefStep(state: this);
      case _FlowStep.tags:       return _Step4(state: this);
      case _FlowStep.success:    return _Step5(state: this);
    }
  }
}

// ── Method Picker ──────────────────────────────────────────────
class _MethodPicker extends StatelessWidget {
  final _SignupFlowState state;
  const _MethodPicker({required this.state});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final scale = (h / 844).clamp(0.8, 1.1);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 14 * scale, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Back to splash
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
          SizedBox(height: 24 * scale),
          Text('Join\nClubPing',
              style: GoogleFonts.nunito(
                  fontSize: 32 * scale, fontWeight: FontWeight.w800,
                  color: AppColors.t1, height: 1.2)),
          SizedBox(height: 8 * scale),
          Text('Choose how to create your account.',
              style: GoogleFonts.nunito(
                  fontSize: 15, color: AppColors.t2, height: 1.5)),
          const SizedBox(height: 32),

          // Apple — iOS only
          if (Platform.isIOS) ...[
            _MethodCard(
              icon: Icons.apple,
              label: 'Continue with Apple',
              subtitle: 'Use your Apple ID',
              onTap: state._loading ? null : () {
                state._method = _AuthMethod.apple;
                state._signInWithApple();
              },
              loading: state._loading && state._method == _AuthMethod.apple,
            ).animate().fadeIn(duration: 400.ms)
                .slideY(begin: 0.2, curve: Curves.easeOutCubic),
            const SizedBox(height: 14),
          ],

          _MethodCard(
            icon: Icons.email_outlined,
            label: 'Email & Password',
            subtitle: 'Create with your email address',
            onTap: () {
              state._method = _AuthMethod.email;
              state._goTo(_FlowStep.credEntry);
            },
          ).animate().fadeIn(duration: 400.ms, delay: 80.ms)
              .slideY(begin: 0.2, curve: Curves.easeOutCubic),
          const SizedBox(height: 14),

          Opacity(
            opacity: 0.45,
            child: const _MethodCard(
              icon: Icons.phone_outlined,
              label: 'Phone Number',
              subtitle: 'Coming soon',
              onTap: null,
            ).animate().fadeIn(duration: 400.ms, delay: 160.ms)
                .slideY(begin: 0.2, curve: Curves.easeOutCubic),
          ),

          if (state._error != null) ...[
            const SizedBox(height: 20),
            _ErrorBanner(message: state._error!),
          ],

          const SizedBox(height: 32),
          Center(
            child: GestureDetector(
              onTap: () => Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder: (_, a, __) => const LoginScreen(),
                  transitionsBuilder: (_, a, __, child) =>
                      FadeTransition(opacity: a, child: child),
                  transitionDuration: const Duration(milliseconds: 300),
                ),
              ),
              child: RichText(
                text: TextSpan(
                  style: GoogleFonts.nunito(
                      fontSize: 14, color: AppColors.t2),
                  children: [
                    const TextSpan(text: 'Already have an account? '),
                    TextSpan(
                      text: 'Log in',
                      style: GoogleFonts.nunito(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text('By continuing you agree to our Terms & Privacy',
                style: GoogleFonts.nunito(
                    fontSize: 11, color: AppColors.t3),
                textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

class _MethodCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback? onTap;
  final bool loading;

  const _MethodCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border, width: 1.5),
          boxShadow: softShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: GoogleFonts.nunito(
                          fontSize: 15, fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: GoogleFonts.nunito(
                          fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
            if (loading)
              const SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(
                      color: AppColors.primary, strokeWidth: 2))
            else
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}

// ── Email credential step ──────────────────────────────────────
class _EmailCredStep extends StatelessWidget {
  final _SignupFlowState state;
  const _EmailCredStep({required this.state});

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'Create\naccount',
      subtitle: "We'll never share your details with other members.",
      onNext: state._createEmailAccount,
      nextLabel: 'Continue',
      loading: state._loading,
      error: state._emailAlreadyExists ? null : state._error,
      extraContent: state._emailAlreadyExists
          ? _LoginPromptBanner(
              message: state._error ?? 'That email is already registered.',
              onLoginTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
            )
          : null,
      child: SoftCard(
        child: Column(
          children: [
            AppTextField(
              label: 'Email',
              hint: 'you@example.com',
              controller: state._emailCtrl,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Password',
              hint: 'At least 6 characters',
              controller: state._passwordCtrl,
              obscureText: state._obscure,
              suffixIcon: GestureDetector(
                onTap: state.toggleObscure,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(
                    state._obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: AppColors.textMuted, size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Phone credential step ──────────────────────────────────────
class _PhoneCredStep extends StatelessWidget {
  final _SignupFlowState state;
  const _PhoneCredStep({required this.state});

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'Your phone\nnumber',
      subtitle: "We'll send a one-time code to verify ownership.",
      onNext: state._sendPhoneOtp,
      nextLabel: 'Send Code',
      loading: state._loading,
      error: state._error,
      child: SoftCard(
        child: AppTextField(
          label: 'Phone Number',
          hint: '+1 555 123 4567',
          controller: state._phoneCtrl,
          keyboardType: TextInputType.phone,
        ),
      ),
    );
  }
}

// ── Phone OTP entry step ───────────────────────────────────────
class _PhoneOtpStep extends StatelessWidget {
  final _SignupFlowState state;
  const _PhoneOtpStep({required this.state});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Enter the\ncode',
              style: GoogleFonts.nunito(
                  fontSize: 28, fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary, height: 1.2)),
          const SizedBox(height: 8),
          Text(
            'Sent to ${state._phoneCtrl.text.trim()}',
            style: GoogleFonts.nunito(
                fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 32),

          _OtpInput(
            controller: state._otpCtrl,
            onFilled: (_) => state._verifyPhoneOtp(),
          ),

          if (state._error != null) ...[
            const SizedBox(height: 16),
            _ErrorBanner(message: state._error!),
          ],

          const SizedBox(height: 32),

          state._loading
              ? const Center(
                  child: CircularProgressIndicator(
                      color: AppColors.primary, strokeWidth: 2))
              : GradientButton(
                  label: 'Verify Code',
                  onPressed: state._verifyPhoneOtp),

          const SizedBox(height: 20),
          Center(
            child: GestureDetector(
              onTap: () {
                state._otpCtrl.clear();
                state._goTo(_FlowStep.credEntry);
              },
              child: Text('Resend code',
                  style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.primary)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Email verify waiting step ──────────────────────────────────
class _EmailVerifyStep extends StatelessWidget {
  final _SignupFlowState state;
  const _EmailVerifyStep({required this.state});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Icon
          Container(
            width: 96, height: 96,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.mark_email_unread_outlined,
                color: AppColors.primary, size: 44),
          ),
          const SizedBox(height: 28),

          Text('Check your inbox',
              style: GoogleFonts.nunito(
                  fontSize: 26, fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary),
              textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Text(
            'We sent a verification link to\n${state._emailCtrl.text.trim()}',
            style: GoogleFonts.nunito(
                fontSize: 14, color: AppColors.textSecondary, height: 1.6),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text('Tap the link in the email, then come back here.',
              style: GoogleFonts.nunito(
                  fontSize: 13, color: AppColors.textMuted, height: 1.5),
              textAlign: TextAlign.center),

          if (state._error != null) ...[
            const SizedBox(height: 20),
            _ErrorBanner(message: state._error!),
          ],

          const SizedBox(height: 32),

          state._loading
              ? const Center(
                  child: CircularProgressIndicator(
                      color: AppColors.primary, strokeWidth: 2))
              : GradientButton(
                  label: "I've verified my email",
                  onPressed: state._checkEmailVerified),

          const SizedBox(height: 16),
          Center(
            child: GestureDetector(
              onTap: state._resendVerificationEmail,
              child: Text('Resend email',
                  style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.primary)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Step 2: Name / Age / Gender ────────────────────────────────
class _Step2 extends StatelessWidget {
  final _SignupFlowState state;
  const _Step2({required this.state});

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'Tell us\nabout you',
      subtitle: "This is how you'll appear to people tonight.",
      onNext: state._next2,
      nextLabel: 'Continue',
      error: state._error,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SoftCard(
            child: Column(
              children: [
                AppTextField(
                  label: 'First name',
                  hint: 'What do people call you?',
                  controller: state._nameCtrl,
                  keyboardType: TextInputType.name,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Age',
                  hint: 'Must be 18+',
                  controller: state._ageCtrl,
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Gender',
              style: GoogleFonts.nunito(
                  fontSize: 13, fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: kGenders
                .map((g) => TagChip(
                      label: g,
                      selected: state._gender == g,
                      onTap: () => state.setGender(g),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

// ── Step 3: Photo ──────────────────────────────────────────────
class _Step3 extends StatelessWidget {
  final _SignupFlowState state;
  const _Step3({required this.state});

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'Add your\nphoto',
      subtitle: 'This is exactly how your card will look on the radar.',
      onNext: () {
        if (state._photo == null) {
          state.setError('Please add a profile photo to continue.');
          return;
        }
        state._goTo(_FlowStep.genderPref);
      },
      nextLabel: state._photo != null ? 'Looks great!' : 'Add Photo',
      error: state._error,
      child: ProfilePhotoPreview(
        file: state._photo,
        onTap: () async {
          final picked =
              await ImagePicker().pickImage(source: ImageSource.gallery);
          if (picked != null) state.setPhoto(File(picked.path));
        },
      ),
    );
  }
}

// ── Gender preference step ─────────────────────────────────────
class _GenderPrefStep extends StatelessWidget {
  final _SignupFlowState state;
  const _GenderPrefStep({required this.state});

  static const _options = [
    ('Women',      Icons.female_rounded),
    ('Men',        Icons.male_rounded),
    ('Both',       Icons.people_rounded),
    ('Non-binary', Icons.transgender_rounded),
    ('Everyone',   Icons.diversity_3_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: "Who are you\ninterested in?",
      subtitle: "We'll show you people who match your preference.",
      onNext: () {
        if (state._interestedIn.isEmpty) {
          state.setError('Please select who you\'re interested in.');
          return;
        }
        state._goTo(_FlowStep.tags);
      },
      nextLabel: 'Continue',
      error: state._error,
      child: Column(
        children: _options.map((opt) {
          final (label, icon) = opt;
          final selected = state._interestedIn == label;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GestureDetector(
              onTap: () => state.setInterestedIn(label),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selected
                        ? AppColors.primary.withValues(alpha: 0.6)
                        : AppColors.border,
                    width: selected ? 2 : 1.5,
                  ),
                  boxShadow: selected
                      ? [BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.18),
                          blurRadius: 16, spreadRadius: 1)]
                      : softShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary.withValues(alpha: 0.18)
                            : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon,
                          color: selected ? AppColors.primary : AppColors.textMuted,
                          size: 22),
                    ),
                    const SizedBox(width: 16),
                    Text(label,
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? AppColors.t1 : AppColors.textSecondary,
                        )),
                    const Spacer(),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 22, height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? AppColors.primary : Colors.transparent,
                        border: Border.all(
                          color: selected ? AppColors.primary : AppColors.border,
                          width: 2,
                        ),
                      ),
                      child: selected
                          ? const Icon(Icons.check_rounded,
                              color: Colors.white, size: 14)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Step 4: Tags ───────────────────────────────────────────────
class _Step4 extends StatefulWidget {
  final _SignupFlowState state;
  const _Step4({required this.state});
  @override
  State<_Step4> createState() => _Step4State();
}

class _Step4State extends State<_Step4> {
  String? _error;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return _StepScaffold(
      title: 'Your vibe\ntonight',
      subtitle: 'Pick 3–5 tags that describe you right now.',
      onNext: () {
        if (s._tags.length < 3) {
          setState(() => _error = 'Select at least 3 tags to continue.');
          return;
        }
        _error = null;
        s._finish();
      },
      nextLabel: s._loading ? 'Creating account…' : 'Almost done!',
      loading: s._loading,
      error: _error,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              gradient: s._tags.isNotEmpty ? brandGradient : null,
              color: s._tags.isEmpty ? AppColors.surfaceVariant : null,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('${s._tags.length} / 5 selected',
                style: GoogleFonts.nunito(
                    fontSize: 13, fontWeight: FontWeight.w600,
                    color: s._tags.isNotEmpty
                        ? Colors.white
                        : AppColors.textMuted)),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: kPersonalityTags.map((tag) {
              final isSelected = s._tags.contains(tag);
              final isDisabled = !isSelected && s._tags.length >= 5;
              return Opacity(
                opacity: isDisabled ? 0.38 : 1.0,
                child: TagChip(
                  label: tag,
                  selected: isSelected,
                  onTap: isDisabled ? null : () {
                    s.toggleTag(tag);
                    // Clear error once the minimum is met
                    if (_error != null && s._tags.length >= 3) {
                      setState(() => _error = null);
                    }
                  },
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ── Step 5: Success ────────────────────────────────────────────
class _Step5 extends StatelessWidget {
  final _SignupFlowState state;
  const _Step5({required this.state});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          Container(
            width: 120, height: 120,
            decoration: BoxDecoration(
              gradient: brandGradient,
              shape: BoxShape.circle,
              boxShadow: glowShadow(AppColors.primary),
            ),
            child: const Icon(Icons.check_rounded,
                color: Colors.white, size: 56),
          ),
          const SizedBox(height: 32),
          Text("You're in.",
              style: GoogleFonts.nunito(
                  fontSize: 32, fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary, height: 1.1)),
          const SizedBox(height: 12),
          Text(
            'Your profile is live.\nStart discovering who\'s here tonight.',
            style: GoogleFonts.nunito(
                fontSize: 16, color: AppColors.textSecondary, height: 1.6),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          GradientButton(
            label: 'Start Discovering  →',
            onPressed: () => Navigator.pushAndRemoveUntil(
              context,
              PageRouteBuilder(
                pageBuilder: (_, a, __) => const MainShell(),
                transitionsBuilder: (_, a, __, child) =>
                    FadeTransition(opacity: a, child: child),
                transitionDuration: const Duration(milliseconds: 400),
              ),
              (route) => false,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ── Helpers called by step widgets ────────────────────────────

// ── Shared step scaffold ───────────────────────────────────────
class _StepScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final VoidCallback onNext;
  final String nextLabel;
  final bool loading;
  final String? error;
  final Widget? extraContent;

  const _StepScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
    required this.onNext,
    required this.nextLabel,
    this.loading = false,
    this.error,
    this.extraContent,
  });

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final scale = (h / 844).clamp(0.8, 1.1);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 24 * scale, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: GoogleFonts.nunito(
                  fontSize: 28 * scale, fontWeight: FontWeight.w800,
                  color: AppColors.t1, height: 1.2)),
          SizedBox(height: 7 * scale),
          Text(subtitle,
              style: GoogleFonts.nunito(
                  fontSize: 14, color: AppColors.t2, height: 1.55)),
          SizedBox(height: 28 * scale),
          child,
          if (extraContent != null) ...[
            const SizedBox(height: 14),
            extraContent!,
          ] else if (error != null) ...[
            const SizedBox(height: 14),
            _ErrorBanner(message: error!),
          ],
          SizedBox(height: 32 * scale),
          loading
              ? const Center(
                  child: CircularProgressIndicator(
                      color: AppColors.primary, strokeWidth: 2))
              : GradientButton(label: nextLabel, onPressed: onNext),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ── Login prompt banner (email already in use) ─────────────────
class _LoginPromptBanner extends StatelessWidget {
  final String message;
  final VoidCallback onLoginTap;
  const _LoginPromptBanner({required this.message, required this.onLoginTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message,
              style: GoogleFonts.nunito(color: AppColors.t1, fontSize: 13)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onLoginTap,
            child: Text('Log in instead  →',
                style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.primary)),
          ),
        ],
      ),
    );
  }
}

// ── Error banner ───────────────────────────────────────────────
class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.nope.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.nope.withValues(alpha: 0.2)),
      ),
      child: Text(message,
          style: GoogleFonts.nunito(color: AppColors.nope, fontSize: 13)),
    );
  }
}

// ── 6-box OTP input ────────────────────────────────────────────
class _OtpInput extends StatefulWidget {
  final TextEditingController controller;
  final Function(String) onFilled;

  const _OtpInput({required this.controller, required this.onFilled});

  @override
  State<_OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<_OtpInput> {
  late final List<TextEditingController> _ctrls;
  late final List<FocusNode>             _nodes;

  @override
  void initState() {
    super.initState();
    _ctrls = List.generate(6, (_) => TextEditingController());
    _nodes = List.generate(6, (_) => FocusNode());
    // Forward changes to parent controller
    for (final c in _ctrls) {
      c.addListener(() {
        widget.controller.text = _ctrls.map((x) => x.text).join();
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _nodes[0].requestFocus();
    });
  }

  @override
  void dispose() {
    for (final c in _ctrls) { c.dispose(); }
    for (final n in _nodes) { n.dispose(); }
    super.dispose();
  }

  void _onChanged(int i, String val) {
    if (val.length > 1) {
      // Paste handling: distribute digits
      final digits = val.replaceAll(RegExp(r'[^0-9]'), '');
      for (int j = 0; j < 6 && j < digits.length; j++) {
        _ctrls[j].text = digits[j];
      }
      final next = digits.length >= 6 ? 5 : digits.length;
      if (next < 6) {
        _nodes[next].requestFocus();
      } else {
        _nodes[5].unfocus();
      }
      setState(() {});
      final code = _ctrls.map((c) => c.text).join();
      if (code.length == 6) widget.onFilled(code);
      return;
    }

    if (val.isEmpty) {
      if (i > 0) {
        _ctrls[i - 1].clear();
        _nodes[i - 1].requestFocus();
      }
      setState(() {});
      return;
    }

    setState(() {});
    if (i < 5) {
      _nodes[i + 1].requestFocus();
    } else {
      _nodes[i].unfocus();
      final code = _ctrls.map((c) => c.text).join();
      if (code.length == 6) widget.onFilled(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (i) => Container(
        width: 46, height: 54,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: TextField(
          controller: _ctrls[i],
          focusNode: _nodes[i],
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 1,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: GoogleFonts.nunito(
              fontSize: 22, fontWeight: FontWeight.w700,
              color: AppColors.textPrimary),
          decoration: InputDecoration(
            counterText: '',
            contentPadding: EdgeInsets.zero,
            filled: true,
            fillColor: AppColors.surface,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.border, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 2),
            ),
          ),
          onChanged: (v) => _onChanged(i, v),
        ),
      )),
    );
  }
}
