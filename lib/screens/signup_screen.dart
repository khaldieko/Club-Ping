import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'main_shell.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  int _step = 1;
  final int _total = 5;
  String _gender = '';
  final Set<String> _tags = {};
  bool _photoAdded = false;
  final _phone    = TextEditingController();
  final _name     = TextEditingController();
  final _age      = TextEditingController();
  final _bio      = TextEditingController();
  final _referral = TextEditingController();

  bool get _referralUsed => _referral.text.trim().isNotEmpty;

  @override
  void dispose() {
    _phone.dispose(); _name.dispose(); _age.dispose();
    _bio.dispose(); _referral.dispose();
    super.dispose();
  }

  void _next() {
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

  void _finish() => Navigator.pushReplacement(context, PageRouteBuilder(
    pageBuilder: (_, a, __) => MainShell(bonusPings: _referralUsed ? 5 : 0),
    transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    transitionDuration: const Duration(milliseconds: 500),
  ));

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(child: Column(children: [
          // Top bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(children: [
              MicroTapScale(
                onTap: _back,
                child: Container(width: 42, height: 42,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    color: Colors.white.withOpacity(0.06),
                    border: Border.all(color: Colors.white.withOpacity(0.10))),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.t2)),
              ),
              const SizedBox(width: 14),
              Expanded(child: StepProgressBar(step: _step, total: _total)),
            ]),
          ),
          // Step content
          Expanded(child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero)
                    .animate(anim),
                child: child)),
            child: KeyedSubtree(key: ValueKey(_step), child: _buildStep()),
          )),
        ])),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 1: return _stepPhone();
      case 2: return _stepIdentity();
      case 3: return _stepPhoto();
      case 4: return _stepVibes();
      case 5: return _stepSuccess();
      default: return const SizedBox();
    }
  }

  Widget _stepWrap({required String title, required String sub, required Widget body}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: GoogleFonts.spaceGrotesk(
          fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.t1,
          shadows: neonTextGlow(AppColors.cyan, intensity: 0.4),
          height: 1.15)),
        const SizedBox(height: 8),
        Text(sub, style: GoogleFonts.spaceGrotesk(fontSize: 14, color: AppColors.t2, height: 1.5)),
        const SizedBox(height: 28),
        body,
      ]),
    );
  }

  Widget _inp(TextEditingController c, String hint, {TextInputType? kb, int lines = 1}) {
    return TextField(
          controller: c, keyboardType: kb, maxLines: lines,
          style: GoogleFonts.spaceGrotesk(fontSize: 15, color: AppColors.t1),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.spaceGrotesk(fontSize: 15, color: AppColors.t3),
            filled: true,
            fillColor: const Color(0x0FFFFFFF),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0x400097A7))),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0x14FFFFFF))),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.cyan, width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16)));
  }

  Widget _stepPhone() => _stepWrap(
    title: "What's your\nnumber?",
    sub: "We'll send a quick code — never shown to anyone.",
    body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _inp(_phone, '+1 (000) 000-0000', kb: TextInputType.phone),
      const SizedBox(height: 20),
      Text('REFERRAL CODE (OPTIONAL)', style: GoogleFonts.spaceGrotesk(
        fontSize: 10, fontWeight: FontWeight.w700,
        color: AppColors.t3, letterSpacing: 1.5)),
      const SizedBox(height: 8),
      AnimatedBuilder(
        animation: _referral,
        builder: (_, __) {
          final used = _referral.text.trim().isNotEmpty;
          return Stack(children: [
            _inp(_referral, 'e.g. alex'),
            if (used)
              Positioned(right: 14, top: 0, bottom: 0,
                child: Center(child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.cyan.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.cyan.withOpacity(0.5))),
                  child: Text('+5 ⚡', style: GoogleFonts.spaceGrotesk(
                    fontSize: 11, fontWeight: FontWeight.w700,
                    color: AppColors.cyan))))),
          ]);
        },
      ),
      const SizedBox(height: 6),
      Text('Get 5 bonus pings when you join with a friend\'s code',
        style: GoogleFonts.spaceGrotesk(fontSize: 11, color: AppColors.t3)),
      const SizedBox(height: 24),
      GradientButton(label: 'Send code', onPressed: _next,
        gradient: const LinearGradient(
          colors: [AppColors.cyan, AppColors.violet],
          begin: Alignment.centerLeft, end: Alignment.centerRight)),
    ]),
  );

  Widget _stepIdentity() => _stepWrap(
    title: "Tell us\nabout you",
    sub: "This is how you appear to people tonight.",
    body: Column(children: [
      _inp(_name, 'Your name'),
      const SizedBox(height: 12),
      _inp(_age, 'Age', kb: TextInputType.number),
      const SizedBox(height: 16),
      Text('GENDER', style: GoogleFonts.spaceGrotesk(
        fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.t3, letterSpacing: 1.5)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: kGenders.map((g) =>
        GenderPill(label: g, selected: _gender == g,
          onTap: () => setState(() => _gender = g))).toList()),
      const SizedBox(height: 24),
      GradientButton(label: 'Continue', onPressed: _next,
        gradient: const LinearGradient(
          colors: [AppColors.cyan, AppColors.violet],
          begin: Alignment.centerLeft, end: Alignment.centerRight)),
    ]),
  );

  Widget _stepPhoto() => _stepWrap(
    title: "Add your\nphoto",
    sub: "Help people recognise you at the club tonight.",
    body: Column(children: [
      MicroTapScale(
        onTap: () => setState(() => _photoAdded = !_photoAdded),
        child: Container(
          width: double.infinity, height: 220,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: _photoAdded ? AppColors.cyan.withOpacity(0.08) : Colors.white.withOpacity(0.04),
            border: Border.all(
              color: _photoAdded ? AppColors.cyan.withOpacity(0.5) : Colors.white.withOpacity(0.08),
              width: _photoAdded ? 1.5 : 1),
            boxShadow: _photoAdded ? neonGlow(AppColors.cyan, intensity: 0.3) : null),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(_photoAdded ? Icons.check_circle_outline_rounded : Icons.add_a_photo_outlined,
              size: 48, color: _photoAdded ? AppColors.cyan : AppColors.t3),
            const SizedBox(height: 12),
            Text(_photoAdded ? 'Photo added!' : 'Tap to add photo',
              style: GoogleFonts.spaceGrotesk(fontSize: 15, fontWeight: FontWeight.w600,
                color: _photoAdded ? AppColors.cyan : AppColors.t2)),
            Text('JPG or PNG  ·  Max 10MB',
              style: GoogleFonts.spaceGrotesk(fontSize: 12, color: AppColors.t3)),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      TextButton(onPressed: _next,
        child: Text('Skip for now', style: GoogleFonts.spaceGrotesk(
          fontSize: 13, color: AppColors.t3))),
      const SizedBox(height: 6),
      GradientButton(label: _photoAdded ? "Looking good!" : "Continue", onPressed: _next,
        gradient: const LinearGradient(
          colors: [AppColors.cyan, AppColors.violet],
          begin: Alignment.centerLeft, end: Alignment.centerRight)),
    ]),
  );

  Widget _stepVibes() => _stepWrap(
    title: "Your vibe\ntonight",
    sub: "Pick up to 5 tags that describe you right now.",
    body: Column(children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: _tags.isNotEmpty ? AppColors.magenta.withOpacity(0.12) : Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _tags.isNotEmpty ? AppColors.magenta.withOpacity(0.4) : Colors.white.withOpacity(0.08))),
        child: Row(children: [
          Icon(Icons.local_fire_department_rounded,
            color: _tags.isNotEmpty ? AppColors.magenta : AppColors.t3, size: 16),
          const SizedBox(width: 7),
          Text('${_tags.length} / 5 selected', style: GoogleFonts.spaceGrotesk(
            fontSize: 13, fontWeight: FontWeight.w600,
            color: _tags.isNotEmpty ? AppColors.magenta : AppColors.t3)),
        ]),
      ),
      Wrap(spacing: 8, runSpacing: 8, children: kPersonalityTags.map((t) {
        final sel = _tags.contains(t);
        final dis = !sel && _tags.length >= 5;
        return Opacity(opacity: dis ? 0.3 : 1.0,
          child: TagChip(label: t, selected: sel,
            color: AppColors.magenta,
            onTap: dis ? null : () => setState(() =>
              sel ? _tags.remove(t) : _tags.add(t))));
      }).toList()),
      const SizedBox(height: 28),
      GradientButton(label: "Let's go!", onPressed: _next,
        gradient: const LinearGradient(
          colors: [AppColors.magenta, AppColors.violet],
          begin: Alignment.centerLeft, end: Alignment.centerRight),
        glowColor: AppColors.magenta),
    ]),
  );

  Widget _stepSuccess() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 700),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            width: 130, height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppColors.cyan, AppColors.magenta, AppColors.violet],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
              boxShadow: neonGlow(AppColors.cyan, intensity: 1.0)),
            child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 72)),
        ),
        const SizedBox(height: 32),
        Text("You're in.", style: GoogleFonts.spaceGrotesk(
          fontSize: 36, fontWeight: FontWeight.w900, color: AppColors.t1,
          shadows: neonTextGlow(AppColors.cyan),
          letterSpacing: -0.5)),
        const SizedBox(height: 12),
        Text("Your profile is live at VOID Nightclub.\nStart scanning the dancefloor.",
          style: GoogleFonts.spaceGrotesk(
            fontSize: 16, color: AppColors.t2, height: 1.6),
          textAlign: TextAlign.center),
        if (_referralUsed) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.cyan.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cyan.withValues(alpha: 0.35))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.bolt_rounded, color: AppColors.cyan, size: 18),
              const SizedBox(width: 6),
              Text('15 pings added to your balance!',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 13, fontWeight: FontWeight.w700,
                  color: AppColors.cyan)),
            ]),
          ),
        ],
        const SizedBox(height: 40),
        GradientButton(
          label: 'Enter ClubPing →',
          onPressed: _finish,
          gradient: const LinearGradient(
            colors: [AppColors.cyan, AppColors.magenta, AppColors.violet],
            begin: Alignment.centerLeft, end: Alignment.centerRight),
          glowColor: AppColors.cyan),
      ]),
    );
  }
}
