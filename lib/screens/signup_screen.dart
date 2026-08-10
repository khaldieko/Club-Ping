import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../models/models.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'main_shell.dart';
import 'privacy_policy_screen.dart';

// ─────────────────────────────────────────────────────────
//  CLUBPING — REDESIGNED SIGNUP SCREEN  v6.0
//  Flow: phone → otp → email → apple → rules → name →
//        birthday → gender → orientation → interests → photo
// ─────────────────────────────────────────────────────────

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  int _step = 1;
  static const int _total = 13;

  // Step 1
  final _phone = TextEditingController();
  final _referral = TextEditingController();

  // Step 2 - OTP
  final List<TextEditingController> _otpCtrl =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocus = List.generate(6, (_) => FocusNode());

  // Step 3
  final _email = TextEditingController();

  // Step 6 - Name
  final _name = TextEditingController();

  // Step 7 - Birthday
  final _bMonth = TextEditingController();
  final _bDay = TextEditingController();
  final _bYear = TextEditingController();
  final _monthFocus = FocusNode();
  final _dayFocus = FocusNode();
  final _yearFocus = FocusNode();

  // Step 8 - Gender
  String _gender = '';
  bool _showGender = false;

  // Step 9 - Orientation
  final Set<String> _orientations = {};
  bool _showOrientation = false;

  // Step 10 - Interests
  final Set<String> _interests = {};

  // Step 11 - Vibe tags
  final Set<String> _vibes = {};

  // Step 12 - Bio
  final _bio = TextEditingController();

  // Step 13 - Photo
  File? _pickedImage;
  final _imagePicker = ImagePicker();

  @override
  void dispose() {
    _phone.dispose();
    _referral.dispose();
    _email.dispose();
    _name.dispose();
    _bio.dispose();
    _bMonth.dispose();
    _bDay.dispose();
    _bYear.dispose();
    _monthFocus.dispose();
    _dayFocus.dispose();
    _yearFocus.dispose();
    for (final c in _otpCtrl) {
      c.dispose();
    }
    for (final f in _otpFocus) {
      f.dispose();
    }
    super.dispose();
  }

  void _next() {
    if (_step == 6) {
      _showWelcomeDialog();
      return;
    }
    if (_step < _total) {
      setState(() => _step++);
    } else {
      _finish();
    }
  }

  void _back() {
    if (_step > 1) {
      setState(() => _step--);
    } else {
      Navigator.pop(context);
    }
  }

  void _skip() {
    if (_step < _total) setState(() => _step++);
  }

  void _finish() => Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, a, __) => const MainShell(),
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: a, child: child),
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );

  void _showWelcomeDialog() {
    final name = _name.text.trim().isEmpty ? 'there' : _name.text.trim();
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (_) => Dialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: AppColors.cyan.withValues(alpha: 0.2)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('⚡', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            Text(
              'Welcome, $name!',
              style: GoogleFonts.nunito(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.t1,
                shadows: neonTextGlow(AppColors.cyan, intensity: 0.3),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "There's a lot out there to discover.\nLet's get your profile set up first.",
              style: GoogleFonts.nunito(
                  fontSize: 14, color: AppColors.t2, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            GradientButton(
              label: "Let's go",
              onPressed: () {
                Navigator.pop(context);
                setState(() => _step++);
              },
              gradient: const LinearGradient(
                colors: [AppColors.cyan, AppColors.violet],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Edit name',
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.t2,
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ── BUILD ───────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final skippable = _step == 4 || _step == 9;
    return AnimatedClubBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Column(children: [
            _topBar(skippable),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                            begin: const Offset(0.04, 0), end: Offset.zero)
                        .animate(anim),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                    key: ValueKey(_step), child: _buildStep()),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _topBar(bool skippable) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Row(children: [
          MicroTapScale(
            onTap: _back,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                color: Colors.white.withValues(alpha: 0.06),
                border:
                    Border.all(color: Colors.white.withValues(alpha: 0.10)),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  size: 16, color: AppColors.t2),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: _progressBar()),
          if (skippable) ...[
            const SizedBox(width: 14),
            GestureDetector(
              onTap: _skip,
              child: Text(
                'SKIP',
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.t3,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ],
        ]),
      );

  Widget _progressBar() {
    final progress = (_step / _total).clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (_, constraints) => Stack(children: [
        Container(
          height: 4,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          height: 4,
          width: constraints.maxWidth * progress,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.cyan, AppColors.magenta],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                  color: AppColors.cyan.withValues(alpha: 0.5), blurRadius: 8),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 1:  return _stepPhone();
      case 2:  return _stepOtp();
      case 3:  return _stepEmail();
      case 4:  return _stepConnectApple();
      case 5:  return _stepHouseRules();
      case 6:  return _stepName();
      case 7:  return _stepBirthday();
      case 8:  return _stepGender();
      case 9:  return _stepOrientation();
      case 10: return _stepInterests();
      case 11: return _stepVibes();
      case 12: return _stepBio();
      case 13: return _stepPhoto();
      default: return const SizedBox();
    }
  }

  // ── SHARED HELPERS ──────────────────────────────────────

  Widget _title(String t) => Text(
        t,
        style: GoogleFonts.nunito(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          color: AppColors.t1,
          shadows: neonTextGlow(AppColors.cyan, intensity: 0.3),
          height: 1.15,
        ),
      );

  Widget _sub(String t) => Text(
        t,
        style: GoogleFonts.nunito(
            fontSize: 14, color: AppColors.t2, height: 1.5),
      );

  Widget _underlineField(
    TextEditingController c,
    String hint, {
    TextInputType? kb,
    FocusNode? focusNode,
    int? maxLength,
    TextAlign align = TextAlign.start,
    double fontSize = 18,
    ValueChanged<String>? onChanged,
  }) =>
      TextField(
        controller: c,
        keyboardType: kb,
        focusNode: focusNode,
        maxLength: maxLength,
        textAlign: align,
        onChanged: onChanged,
        style: GoogleFonts.nunito(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: AppColors.t1),
        decoration: InputDecoration(
          hintText: hint,
          counterText: '',
          hintStyle: GoogleFonts.nunito(
              fontSize: fontSize,
              color: AppColors.t3.withValues(alpha: 0.6),
              fontWeight: FontWeight.w400),
          filled: false,
          enabledBorder: const UnderlineInputBorder(
            borderSide:
                BorderSide(color: AppColors.border2, width: 1.5),
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.cyan, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      );

  Widget _nextButton(String label,
          {LinearGradient? gradient, VoidCallback? onPressed}) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
        child: GradientButton(
          label: label,
          onPressed: onPressed ?? _next,
          gradient: gradient ??
              const LinearGradient(
                colors: [AppColors.cyan, AppColors.violet],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
        ),
      );

  Widget _selectionTile({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    String? subtitle,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: MicroTapScale(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: double.infinity,
            padding: EdgeInsets.symmetric(
                horizontal: 18,
                vertical: subtitle != null ? 14 : 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: selected
                  ? AppColors.cyan.withValues(alpha: 0.10)
                  : Colors.white.withValues(alpha: 0.04),
              border: Border.all(
                color: selected
                    ? AppColors.cyan.withValues(alpha: 0.65)
                    : Colors.white.withValues(alpha: 0.10),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(
                    label,
                    style: GoogleFonts.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color:
                          selected ? AppColors.cyan : AppColors.t1,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: AppColors.t2,
                          height: 1.4),
                    ),
                  ],
                ]),
              ),
              if (selected)
                const Icon(Icons.check_rounded,
                    color: AppColors.cyan, size: 20),
            ]),
          ),
        ),
      );

  Widget _cpCheckbox(bool value, VoidCallback onToggle) =>
      GestureDetector(
        onTap: onToggle,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            color: value
                ? AppColors.cyan.withValues(alpha: 0.15)
                : Colors.transparent,
            border: Border.all(
              color: value
                  ? AppColors.cyan
                  : Colors.white.withValues(alpha: 0.2),
              width: 1.5,
            ),
          ),
          child: value
              ? const Icon(Icons.check_rounded,
                  color: AppColors.cyan, size: 14)
              : null,
        ),
      );

  // ── STEP 1: PHONE ───────────────────────────────────────

  Widget _stepPhone() => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title("Can we get\nyour number?"),
              const SizedBox(height: 10),
              _sub("We'll send a quick verification code, never show this to anyone."),
              const SizedBox(height: 36),
              Row(children: [
                // Country code pill
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: Colors.white.withValues(alpha: 0.05),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Text('🇺🇸',
                        style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 6),
                    Text('+1',
                        style: GoogleFonts.nunito(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.t1)),
                    const SizedBox(width: 2),
                    const Icon(Icons.arrow_drop_down_rounded,
                        color: AppColors.t3, size: 20),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _underlineField(_phone, '000 000 0000',
                      kb: TextInputType.phone),
                ),
              ]),
              const SizedBox(height: 24),
              Text(
                'By entering your number, you agree to receive texts about your account including verification codes, account alerts, reminders, and updates (e.g. Matches, unread messages).',
                style: GoogleFonts.nunito(
                    fontSize: 12, color: AppColors.t3, height: 1.5),
              ),
              const SizedBox(height: 6),
              Text(
                'Message frequency varies and data rates may apply. Reply STOP to cancel.',
                style: GoogleFonts.nunito(
                    fontSize: 12, color: AppColors.t3, height: 1.5),
              ),
              const SizedBox(height: 28),
              Text(
                'REFERRAL CODE (OPTIONAL)',
                style: GoogleFonts.nunito(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.t3,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 10),
              AnimatedBuilder(
                animation: _referral,
                builder: (_, __) {
                  final used = _referral.text.trim().isNotEmpty;
                  return Stack(children: [
                    TextField(
                      controller: _referral,
                      style: GoogleFonts.nunito(
                          fontSize: 15, color: AppColors.t1),
                      decoration: InputDecoration(
                        hintText: 'e.g. alex',
                        hintStyle: GoogleFonts.nunito(
                            fontSize: 15, color: AppColors.t3),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                              color: AppColors.cyan.withValues(alpha: 0.3)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.10)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                              color: AppColors.cyan, width: 1.5),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 16),
                      ),
                    ),
                    if (used)
                      Positioned(
                        right: 14,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.cyan.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: AppColors.cyan.withValues(alpha: 0.5)),
                            ),
                            child: Text(
                              '+5 ⚡',
                              style: GoogleFonts.nunito(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.cyan,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ]);
                },
              ),
              const SizedBox(height: 8),
              Text(
                "Get 5 bonus pings when you join with a friend's code",
                style: GoogleFonts.nunito(
                    fontSize: 12, color: AppColors.t3, height: 1.4),
              ),
            ]),
          ),
        ),
        _nextButton('Next'),
      ]);

  // ── STEP 2: OTP ─────────────────────────────────────────

  Widget _stepOtp() => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title("Enter\nyour code"),
              const SizedBox(height: 10),
              Text(
                '+1 ${_phone.text.isEmpty ? 'your number' : _phone.text}',
                style: GoogleFonts.nunito(
                    fontSize: 14, color: AppColors.t2),
              ),
              const SizedBox(height: 36),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children:
                    List.generate(6, (i) => _otpBox(i)),
              ),
              const SizedBox(height: 28),
              Row(children: [
                Text("Didn't get anything? No worries, let's try ",
                    style: GoogleFonts.nunito(
                        fontSize: 13, color: AppColors.t2)),
                GestureDetector(
                  onTap: () {},
                  child: Text(
                    'Resend',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.cyan,
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ),
        _nextButton('Next'),
      ]);

  Widget _otpBox(int i) => SizedBox(
        width: 46,
        child: TextField(
          controller: _otpCtrl[i],
          focusNode: _otpFocus[i],
          textAlign: TextAlign.center,
          maxLength: 1,
          keyboardType: TextInputType.number,
          style: GoogleFonts.nunito(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.t1,
          ),
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.05),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.12)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                  color: AppColors.cyan, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
          onChanged: (v) {
            if (v.isNotEmpty && i < 5) {
              _otpFocus[i + 1].requestFocus();
            } else if (v.isEmpty && i > 0) {
              _otpFocus[i - 1].requestFocus();
            }
          },
        ),
      );

  // ── STEP 3: EMAIL ───────────────────────────────────────

  Widget _stepEmail() => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title("Your email?"),
              const SizedBox(height: 36),
              _underlineField(_email, 'your@email.com',
                  kb: TextInputType.emailAddress),
              const SizedBox(height: 14),
              _sub("Don't lose access to your account, verify your email."),
            ]),
          ),
        ),
        _nextButton('Next'),
      ]);

  // ── STEP 4: CONNECT APPLE ───────────────────────────────

  Widget _stepConnectApple() => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title("Connect an\naccount to\nlog in faster"),
              const SizedBox(height: 12),
              _sub("If your phone number or email changes, use your connected account to log in and update your profile."),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
          child: MicroTapScale(
            onTap: _next,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(50),
                border:
                    Border.all(color: Colors.white.withValues(alpha: 0.15)),
              ),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                const Icon(Icons.apple_rounded,
                    color: Colors.white, size: 22),
                const SizedBox(width: 10),
                Text(
                  'Continue with Apple',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.t1,
                  ),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ]);

  // ── STEP 5: HOUSE RULES ─────────────────────────────────

  Widget _stepHouseRules() => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // ClubPing logo
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppColors.cyan, AppColors.violet],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: neonGlow(AppColors.cyan, intensity: 0.6),
                ),
                child: const Icon(Icons.bolt_rounded,
                    color: Colors.white, size: 34),
              ),
              const SizedBox(height: 20),
              _title("Welcome to\nClubPing."),
              const SizedBox(height: 6),
              _sub("Please follow these House Rules."),
              const SizedBox(height: 28),
              _rule("Be yourself.",
                  "Make sure your photo, age, and bio are true to who you are."),
              _rule("Stay safe.",
                  "Don't be too quick to share personal details like your home address or workplace."),
              _rule("Play it cool.",
                  "Respect everyone and treat them how you'd want to be treated on a night out."),
              _rule("Be proactive.",
                  "Always report behaviour that makes others feel unsafe or uncomfortable."),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const PrivacyPolicyScreen()),
                ),
                child: Text(
                  'Read our Privacy Policy',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.cyan,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.cyan,
                  ),
                ),
              ),
            ]),
          ),
        ),
        _nextButton(
          'I agree',
          gradient: const LinearGradient(
            colors: [AppColors.cyan, AppColors.magenta, AppColors.violet],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
        ),
      ]);

  Widget _rule(String title, String body) => Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: GoogleFonts.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.t1)),
          const SizedBox(height: 4),
          Text(body,
              style: GoogleFonts.nunito(
                  fontSize: 14, color: AppColors.t2, height: 1.5)),
        ]),
      );

  // ── STEP 6: NAME ────────────────────────────────────────

  Widget _stepName() => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title("What's your\nfirst name?"),
              const SizedBox(height: 36),
              _underlineField(_name, 'Enter first name'),
              const SizedBox(height: 14),
              RichText(
                text: TextSpan(children: [
                  TextSpan(
                    text: "This is how you'll appear on your profile.  ",
                    style: GoogleFonts.nunito(
                        fontSize: 13, color: AppColors.t2),
                  ),
                  TextSpan(
                    text: "Can't change it later.",
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.t2,
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
        _nextButton('Next'),
      ]);

  // ── STEP 7: BIRTHDAY ────────────────────────────────────

  Widget _stepBirthday() => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title("Your b-day?"),
              const SizedBox(height: 40),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                  child: _underlineField(
                    _bMonth,
                    'MM',
                    kb: TextInputType.number,
                    focusNode: _monthFocus,
                    maxLength: 2,
                    align: TextAlign.center,
                    fontSize: 30,
                    onChanged: (v) {
                      if (v.length == 2) _dayFocus.requestFocus();
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text('/',
                      style: GoogleFonts.nunito(
                          fontSize: 30,
                          color: AppColors.t3,
                          fontWeight: FontWeight.w300)),
                ),
                Expanded(
                  child: _underlineField(
                    _bDay,
                    'DD',
                    kb: TextInputType.number,
                    focusNode: _dayFocus,
                    maxLength: 2,
                    align: TextAlign.center,
                    fontSize: 30,
                    onChanged: (v) {
                      if (v.length == 2) _yearFocus.requestFocus();
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text('/',
                      style: GoogleFonts.nunito(
                          fontSize: 30,
                          color: AppColors.t3,
                          fontWeight: FontWeight.w300)),
                ),
                Expanded(
                  flex: 2,
                  child: _underlineField(
                    _bYear,
                    'YYYY',
                    kb: TextInputType.number,
                    focusNode: _yearFocus,
                    maxLength: 4,
                    align: TextAlign.center,
                    fontSize: 30,
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              _sub("Your profile shows your age, not your birth date."),
            ]),
          ),
        ),
        _nextButton('Next'),
      ]);

  // ── STEP 8: GENDER ──────────────────────────────────────

  Widget _stepGender() => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title("What's your\ngender?"),
              const SizedBox(height: 10),
              _sub("Select all that describe you, we use this to show your profile to the right people."),
              const SizedBox(height: 24),
              _selectionTile(
                  label: 'Man',
                  selected: _gender == 'Man',
                  onTap: () => setState(() => _gender = 'Man')),
              _selectionTile(
                  label: 'Woman',
                  selected: _gender == 'Woman',
                  onTap: () => setState(() => _gender = 'Woman')),
              _selectionTile(
                  label: 'Beyond Binary',
                  selected: _gender == 'Beyond Binary',
                  onTap: () => setState(() => _gender = 'Beyond Binary')),
              const SizedBox(height: 14),
              Row(children: [
                _cpCheckbox(_showGender,
                    () => setState(() => _showGender = !_showGender)),
                const SizedBox(width: 10),
                Text('Show gender on profile',
                    style: GoogleFonts.nunito(
                        fontSize: 14, color: AppColors.t2)),
              ]),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const PrivacyPolicyScreen())),
                child: Text(
                  'Learn how ClubPing uses this info',
                  style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: AppColors.cyan,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),
        ),
        _nextButton('Next'),
      ]);

  // ── STEP 9: ORIENTATION ─────────────────────────────────

  static const _orientationOptions = [
    ('Straight', 'Exclusively attracted to members of the opposite gender'),
    ('Gay', 'An umbrella term for someone attracted to members of their own gender'),
    ('Lesbian', 'A woman emotionally, romantically, or sexually attracted to other women'),
    ('Bisexual', 'Emotional, romantic, or sexual attraction to people of more than one gender'),
    ('Demisexual', 'Sexual attraction only after forming a strong emotional connection'),
    ('Pansexual', 'Attracted to people regardless of gender'),
    ('Queer', 'A broad term expressing a spectrum of sexual orientations and identities'),
    ('Questioning', 'Exploring sexual orientation and/or gender identity'),
    ('Not listed', 'Tell us what\'s missing'),
  ];

  Widget _stepOrientation() => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title("What's your\nsexual\norientation?"),
              const SizedBox(height: 10),
              _sub("Pick the one that best describes you."),
              const SizedBox(height: 24),
              ..._orientationOptions.map((o) => _selectionTile(
                    label: o.$1,
                    subtitle: o.$2,
                    selected: _orientations.contains(o.$1),
                    onTap: () => setState(() {
                      _orientations.clear();
                      _orientations.add(o.$1);
                    }),
                  )),
              const SizedBox(height: 14),
              Row(children: [
                _cpCheckbox(
                    _showOrientation,
                    () => setState(
                        () => _showOrientation = !_showOrientation)),
                const SizedBox(width: 10),
                Text('Show sexual orientation on profile',
                    style: GoogleFonts.nunito(
                        fontSize: 14, color: AppColors.t2)),
              ]),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const PrivacyPolicyScreen())),
                child: Text(
                  'Learn how ClubPing uses this info',
                  style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: AppColors.cyan,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),
        ),
        _nextButton('Next'),
      ]);

  // ── STEP 10: INTERESTS ──────────────────────────────────

  Widget _stepInterests() => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title("Who are you\ninterested\nin seeing?"),
              const SizedBox(height: 10),
              _sub("Select all that apply, we'll show you the right people in the club tonight."),
              const SizedBox(height: 24),
              for (final opt in ['Men', 'Women', 'Beyond Binary', 'Everyone'])
                _selectionTile(
                  label: opt,
                  selected: _interests.contains(opt),
                  onTap: () => setState(() {
                    if (opt == 'Everyone') {
                      _interests..clear()..add('Everyone');
                    } else {
                      _interests.remove('Everyone');
                      if (_interests.contains(opt)) {
                        if (_interests.length > 1) _interests.remove(opt);
                      } else {
                        _interests.add(opt);
                      }
                      const specific = {'Men', 'Women', 'Beyond Binary'};
                      if (specific.every(_interests.contains)) {
                        _interests..clear()..add('Everyone');
                      }
                    }
                  }),
                ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const PrivacyPolicyScreen())),
                child: Text(
                  'Learn how ClubPing uses this info',
                  style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: AppColors.cyan,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),
        ),
        _nextButton('Next'),
      ]);

  // ── STEP 11: VIBE TAGS ──────────────────────────────────

  Widget _stepVibes() => Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title("Your vibe\ntonight"),
              const SizedBox(height: 10),
              _sub("Pick 3 tags that describe you right now. These show on your profile and on the Discover tab."),
              const SizedBox(height: 20),
              // Counter badge
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: _vibes.isNotEmpty
                      ? AppColors.magenta.withValues(alpha: 0.12)
                      : Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _vibes.isNotEmpty
                        ? AppColors.magenta.withValues(alpha: 0.4)
                        : Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: _vibes.isNotEmpty
                        ? AppColors.magenta
                        : AppColors.t3,
                    size: 16,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '${_vibes.length} / 3 selected',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _vibes.isNotEmpty
                          ? AppColors.magenta
                          : AppColors.t3,
                    ),
                  ),
                ]),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kPersonalityTags.map((t) {
                  final sel = _vibes.contains(t);
                  final disabled = !sel && _vibes.length >= 3;
                  return Opacity(
                    opacity: disabled ? 0.35 : 1.0,
                    child: TagChip(
                      label: t,
                      selected: sel,
                      color: AppColors.magenta,
                      onTap: disabled
                          ? null
                          : () => setState(() =>
                              sel ? _vibes.remove(t) : _vibes.add(t)),
                    ),
                  );
                }).toList(),
              ),
            ]),
          ),
        ),
        _nextButton(
          _vibes.length == 3 ? 'Next' : 'Skip for now',
          gradient: _vibes.length == 3
              ? const LinearGradient(
                  colors: [AppColors.magenta, AppColors.violet],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : const LinearGradient(
                  colors: [AppColors.t3, AppColors.t3],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
        ),
      ]);

  // ── STEP 12: BIO ────────────────────────────────────────

  Widget _stepBio() {
    const maxChars = 150;
    return Column(children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _title("Write a\nshort bio"),
            const SizedBox(height: 10),
            _sub("Tell people in the club a little about yourself. You can always update this later in your profile."),
            const SizedBox(height: 32),
            AnimatedBuilder(
              animation: _bio,
              builder: (_, __) {
                final count = _bio.text.length;
                final nearLimit = count >= maxChars - 20;
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  TextField(
                    controller: _bio,
                    maxLines: 5,
                    maxLength: maxChars,
                    style: GoogleFonts.nunito(
                        fontSize: 15,
                        color: AppColors.t1,
                        height: 1.55),
                    decoration: InputDecoration(
                      hintText:
                          "e.g. Third espresso martini deep. Ask me about the terrace 🌙",
                      hintStyle: GoogleFonts.nunito(
                          fontSize: 14,
                          color: AppColors.t3,
                          height: 1.55),
                      counterText: '',
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.05),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.10)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(
                            color: AppColors.cyan, width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.all(18),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Keep it short and real.',
                        style: GoogleFonts.nunito(
                            fontSize: 12, color: AppColors.t3),
                      ),
                      Text(
                        '$count / $maxChars',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: nearLimit
                              ? AppColors.magenta
                              : AppColors.t3,
                        ),
                      ),
                    ],
                  ),
                ]);
              },
            ),
          ]),
        ),
      ),
      AnimatedBuilder(
        animation: _bio,
        builder: (_, __) {
          final hasText = _bio.text.trim().isNotEmpty;
          return hasText
              ? _nextButton('Next')
              : Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 32),
                  child: GestureDetector(
                    onTap: _next,
                    child: Container(
                      width: double.infinity,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.white.withValues(alpha: 0.05),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10)),
                      ),
                      child: Center(
                        child: Text(
                          'Skip, add bio later',
                          style: GoogleFonts.nunito(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.t3,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
        },
      ),
    ]);
  }

  // ── STEP 13: PHOTO ──────────────────────────────────────

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 36, height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text('Choose a photo',
                style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.t1)),
            const SizedBox(height: 20),
            _sourceOption(
              icon: Icons.photo_library_outlined,
              label: 'Choose from camera roll',
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            const SizedBox(height: 10),
            _sourceOption(
              icon: Icons.camera_alt_outlined,
              label: 'Take a photo now',
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            const SizedBox(height: 16),
          ]),
        ),
      ),
    );
    if (source == null) return;
    final picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1080,
    );
    if (picked != null) {
      setState(() => _pickedImage = File(picked.path));
    }
  }

  Widget _sourceOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) =>
      MicroTapScale(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: Colors.white.withValues(alpha: 0.05),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          child: Row(children: [
            Icon(icon, color: AppColors.cyan, size: 22),
            const SizedBox(width: 14),
            Text(label,
                style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.t1)),
          ]),
        ),
      );

  Widget _stepPhoto() {
    final hasPhoto = _pickedImage != null;
    return Column(children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _title("Add your\nbest photo"),
            const SizedBox(height: 10),
            _sub("This is your profile picture and the only photo others will see of you in the club. Make it count."),
            const SizedBox(height: 28),
            AspectRatio(
              aspectRatio: 3 / 4,
              child: MicroTapScale(
                onTap: _pickPhoto,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: hasPhoto
                      ? Colors.transparent
                      : Colors.white.withValues(alpha: 0.04),
                  border: Border.all(
                    color: hasPhoto
                        ? AppColors.cyan.withValues(alpha: 0.65)
                        : Colors.white.withValues(alpha: 0.10),
                    width: hasPhoto ? 1.5 : 1,
                  ),
                  boxShadow:
                      hasPhoto ? neonGlow(AppColors.cyan, intensity: 0.3) : null,
                ),
                clipBehavior: Clip.antiAlias,
                child: hasPhoto
                    ? Stack(children: [
                        Positioned.fill(
                          child: Image.file(
                            _pickedImage!,
                            fit: BoxFit.cover,
                          ),
                        ),
                        // Retake overlay
                        Positioned(
                          bottom: 12,
                          right: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2)),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.edit_outlined,
                                  color: Colors.white, size: 14),
                              const SizedBox(width: 5),
                              Text('Change',
                                  style: GoogleFonts.nunito(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white)),
                            ]),
                          ),
                        ),
                      ])
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.07),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.12)),
                            ),
                            child: const Icon(Icons.add_rounded,
                                color: AppColors.t3, size: 32),
                          ),
                          const SizedBox(height: 16),
                          Text('Tap to add photo',
                              style: GoogleFonts.nunito(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.t2)),
                          const SizedBox(height: 4),
                          Text('Camera roll or take a new one',
                              style: GoogleFonts.nunito(
                                  fontSize: 12, color: AppColors.t3)),
                        ],
                      ),
              ),
            ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: hasPhoto
                      ? AppColors.cyan.withValues(alpha: 0.12)
                      : Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(20),
                  border: hasPhoto
                      ? Border.all(color: AppColors.cyan.withValues(alpha: 0.4))
                      : null,
                ),
                child: Text(
                  '${hasPhoto ? 1 : 0} / 1',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: hasPhoto ? AppColors.cyan : AppColors.t3,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  hasPhoto
                      ? 'Looking good! You can update this in Settings anytime.'
                      : 'Add 1 to start. We recommend a clear face photo.',
                  style:
                      GoogleFonts.nunito(fontSize: 12, color: AppColors.t2),
                ),
              ),
            ]),
          ]),
        ),
      ),
      _nextButton(
        hasPhoto ? "Done ⚡" : 'Add a Photo to Continue',
        onPressed: hasPhoto ? _next : null,
        gradient: const LinearGradient(
          colors: [AppColors.cyan, AppColors.magenta, AppColors.violet],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
    ]);
  }
}
