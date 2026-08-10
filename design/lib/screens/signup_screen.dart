import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'main_shell.dart';

// ─────────────────────────────────────────────────────────
//  SIGNUP SCREEN v3 — 5-step onboarding with subtle bg
// ─────────────────────────────────────────────────────────
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  int _step = 1;
  static const int _total = 5;
  final _phoneCtrl = TextEditingController();
  final _nameCtrl  = TextEditingController();
  final _ageCtrl   = TextEditingController();
  String _gender   = '';
  final Set<String> _tags = {};
  bool _photoAdded = false;

  @override
  void dispose() { _phoneCtrl.dispose(); _nameCtrl.dispose(); _ageCtrl.dispose(); super.dispose(); }

  void _next() {
    if (_step < _total) { setState(() => _step++); }
    else {
      Navigator.pushReplacement(context, PageRouteBuilder(
        pageBuilder: (_, a, __) => const MainShell(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ));
    }
  }
  void _back() { if (_step > 1) {
    setState(() => _step--);
  } else {
    Navigator.pop(context);
  } }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: AnimatedClubBackground(
        showFullScene: false, // subtle inner scene
        child: SafeArea(child: Column(children: [
          // Header
          Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 0), child: Row(children: [
            GestureDetector(onTap: _back, child: Container(
              width: 42, height: 42,
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border2), boxShadow: cardShadow),
              child: const Icon(Icons.chevron_left_rounded, color: AppColors.t2, size: 26),
            )),
            const SizedBox(width: 14),
            Expanded(child: StepProgressBar(step: _step, total: _total)),
          ])),
          const SizedBox(height: 4),
          // Animated step content
          Expanded(child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, anim) => FadeTransition(opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero)
                    .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
                child: child)),
            child: KeyedSubtree(key: ValueKey(_step), child: _buildStep()),
          )),
        ])),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 1: return _Scaffold(title: "What's your\nnumber?", sub: "We'll send a quick code — never shown to others.", btnLabel: 'Send Code', onNext: _next,
        child: _FieldBlock(children: [
          const _Lbl('Mobile number'),
          TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone,
            style: GoogleFonts.dmSans(fontSize: 16, color: AppColors.t1),
            decoration: const InputDecoration(hintText: '+1 (000) 000-0000',
              prefixIcon: Icon(Icons.phone_outlined, color: AppColors.t3, size: 20))),
        ]));

      case 2: return _Scaffold(title: 'Tell us\nabout you', sub: 'This is how you appear tonight.', btnLabel: 'Continue', onNext: _next,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _FieldBlock(children: [
            const _Lbl('First name'),
            TextField(controller: _nameCtrl, style: GoogleFonts.dmSans(fontSize: 16, color: AppColors.t1),
              decoration: const InputDecoration(hintText: 'Your name')),
            const SizedBox(height: 14),
            const _Lbl('Age'),
            TextField(controller: _ageCtrl, keyboardType: TextInputType.number,
              style: GoogleFonts.dmSans(fontSize: 16, color: AppColors.t1),
              decoration: const InputDecoration(hintText: '18+')),
          ]),
          const SizedBox(height: 20),
          const _Lbl('Gender'),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: kGenders.map((g) => GenderPill(
            label: g, selected: _gender == g,
            onTap: () => setState(() => _gender = g),
          )).toList()),
        ]));

      case 3: return _Scaffold(title: 'Add your\nphoto', sub: 'Help people recognise you tonight.', btnLabel: _photoAdded ? 'Looking good!' : 'Continue', onNext: _next,
        child: Column(children: [
          GestureDetector(onTap: () => setState(() => _photoAdded = !_photoAdded),
            child: AnimatedContainer(duration: const Duration(milliseconds: 220),
              width: double.infinity, height: 240,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _photoAdded ? AppColors.primary : AppColors.border2,
                  width: _photoAdded ? 2 : 1),
                boxShadow: _photoAdded ? neonGlow(AppColors.primary, intensity: 0.3) : cardShadow,
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                AnimatedContainer(duration: const Duration(milliseconds: 220),
                  width: 66, height: 66,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    color: _photoAdded ? AppColors.primary.withValues(alpha: 0.2) : AppColors.cardHigh,
                    boxShadow: _photoAdded ? neonGlow(AppColors.primary, intensity: 0.5) : null),
                  child: Icon(_photoAdded ? Icons.check_rounded : Icons.add_a_photo_outlined,
                    color: _photoAdded ? AppColors.primary : AppColors.t3, size: 30)),
                const SizedBox(height: 12),
                Text(_photoAdded ? 'Photo added!' : 'Tap to add photo',
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600,
                    color: _photoAdded ? AppColors.primary : AppColors.t2)),
                const SizedBox(height: 4),
                Text('JPG or PNG · Max 10MB', style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.t3)),
              ]),
            )),
          const SizedBox(height: 12),
          GestureDetector(onTap: _next, child: Center(child: Text('Skip for now',
            style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.t3)))),
        ]));

      case 4: return _Scaffold(title: 'Your vibe\ntonight', sub: 'Pick up to 5 tags that describe you right now.', btnLabel: "Let's go!", onNext: _next,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Counter badge
          AnimatedContainer(duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              gradient: _tags.isNotEmpty ? brandGradient : null,
              color: _tags.isEmpty ? AppColors.card : null,
              borderRadius: BorderRadius.circular(20),
              border: _tags.isEmpty ? Border.all(color: AppColors.border) : null,
              boxShadow: _tags.isNotEmpty ? neonGlow(AppColors.primary, intensity: 0.35) : null,
            ),
            child: Text('${_tags.length} / 5 selected', style: GoogleFonts.outfit(
              fontSize: 13, fontWeight: FontWeight.w600,
              color: _tags.isNotEmpty ? Colors.white : AppColors.t3))),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: kPersonalityTags.map((t) {
            final sel = _tags.contains(t);
            final dis = !sel && _tags.length >= 5;
            return Opacity(opacity: dis ? 0.32 : 1.0,
              child: TagChip(label: t, selected: sel,
                onTap: dis ? null : () => setState(() => sel ? _tags.remove(t) : _tags.add(t))));
          }).toList()),
        ]));

      case 5: return _SuccessStep(onNext: _next);
      default: return const SizedBox.shrink();
    }
  }
}

// ── Step scaffold ──────────────────────────────────────────
class _Scaffold extends StatelessWidget {
  final String title, sub, btnLabel;
  final Widget child;
  final VoidCallback onNext;
  const _Scaffold({required this.title, required this.sub, required this.btnLabel, required this.child, required this.onNext});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.t1, height: 1.2)),
      const SizedBox(height: 7),
      Text(sub, style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.t2, height: 1.55)),
      const SizedBox(height: 24),
      child,
      const SizedBox(height: 32),
      GradientButton(label: btnLabel, onPressed: onNext),
    ]),
  );
}

class _FieldBlock extends StatelessWidget {
  final List<Widget> children;
  const _FieldBlock({required this.children});
  @override
  Widget build(BuildContext context) => GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children));
}

class _Lbl extends StatelessWidget {
  final String text;
  const _Lbl(this.text);
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700,
      color: AppColors.t3, letterSpacing: 0.6)));
}

// ── Success step ───────────────────────────────────────────
class _SuccessStep extends StatefulWidget {
  final VoidCallback onNext;
  const _SuccessStep({required this.onNext});
  @override
  State<_SuccessStep> createState() => _SuccessStepState();
}

class _SuccessStepState extends State<_SuccessStep> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale, _glow;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
    _scale = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.1), weight: 65),
      TweenSequenceItem(tween: Tween(begin: 1.1, end: 1.0), weight: 35),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    _glow = CurvedAnimation(parent: _ctrl, curve: const Interval(0.5, 1.0));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(28, 20, 28, 32),
    child: Column(children: [
      const Spacer(),
      AnimatedBuilder(animation: _ctrl, builder: (_, __) => Transform.scale(
        scale: _scale.value,
        child: Container(
          width: 120, height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: brandGradientVert,
            boxShadow: neonGlow(AppColors.secondary, intensity: _glow.value * 1.2),
          ),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 58),
        ),
      )),
      const SizedBox(height: 30),
      Text("You're in.", style: GoogleFonts.outfit(fontSize: 34, fontWeight: FontWeight.w800, color: AppColors.t1)),
      const SizedBox(height: 10),
      Text("Your profile is live at VOID Nightclub.\nStart discovering who's here tonight.",
        style: GoogleFonts.dmSans(fontSize: 15, color: AppColors.t2, height: 1.65), textAlign: TextAlign.center),
      const Spacer(),
      GradientButton(label: 'Start Discovering  →', onPressed: widget.onNext),
      const SizedBox(height: 16),
    ]),
  );
}
