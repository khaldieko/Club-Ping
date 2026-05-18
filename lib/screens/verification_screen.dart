import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import '../services/verification_service.dart';

// ─────────────────────────────────────────────────────────
//  VerificationScreen — 3-step: ID photo → selfie → submit
//  Spec: BUILD_GUIDE.md §7.15 / BACKEND_SPEC.md §3.6 + §11
//
//  Gate: both users must submit before a chat session can start.
//  Submitting unlocks chat immediately (does NOT wait for mod review).
// ─────────────────────────────────────────────────────────

enum _VerifyStep { id, selfie, submitting, done }

class VerificationScreen extends StatefulWidget {
  final VoidCallback? onVerified;
  const VerificationScreen({super.key, this.onVerified});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  _VerifyStep _step = _VerifyStep.id;
  File? _idFile;
  File? _selfieFile;
  String? _error;
  double _uploadProgress = 0;

  Future<void> _pickImage({required bool isId}) async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 88,
    );
    if (picked == null) return;
    setState(() {
      if (isId) {
        _idFile = File(picked.path);
        _step = _VerifyStep.selfie;
      } else {
        _selfieFile = File(picked.path);
      }
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_idFile == null || _selfieFile == null) return;
    setState(() { _step = _VerifyStep.submitting; _error = null; });

    try {
      await VerificationService.submitVerification(
        idFile: _idFile!,
        selfie: _selfieFile!,
        onProgress: (p) => setState(() => _uploadProgress = p),
      );
      if (mounted) setState(() => _step = _VerifyStep.done);
    } catch (e) {
      if (mounted) {
        setState(() {
          _step = _VerifyStep.selfie;
          _error = 'Upload failed. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      showFullScene: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: _step != _VerifyStep.done
            ? AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: _step != _VerifyStep.submitting
                    ? IconButton(
                        icon: const Icon(Icons.arrow_back_ios_rounded,
                            color: Colors.white),
                        onPressed: () {
                          if (_step == _VerifyStep.selfie) {
                            setState(() => _step = _VerifyStep.id);
                          } else {
                            Navigator.maybePop(context);
                          }
                        },
                      )
                    : null,
              )
            : null,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: switch (_step) {
              _VerifyStep.id       => _IdStep(onCapture: () => _pickImage(isId: true), error: _error), // ignore: prefer_const_constructors
              _VerifyStep.selfie   => _SelfieStep(
                  selfieFile: _selfieFile,
                  onCapture: () => _pickImage(isId: false),
                  onSubmit: _selfieFile != null ? _submit : null,
                  error: _error,
                ),
              _VerifyStep.submitting => _SubmittingStep(progress: _uploadProgress),
              _VerifyStep.done     => _DoneStep(onContinue: widget.onVerified),
            },
          ),
        ),
      ),
    );
  }
}

// ── Step 1: ID capture ───────────────────────────────────

class _IdStep extends StatelessWidget {
  final VoidCallback onCapture;
  final String? error;
  const _IdStep({required this.onCapture, this.error});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        const _ProgressDots(current: 0),
        const SizedBox(height: 32),
        Text('Show your ID',
            style: GoogleFonts.nunito(
                fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.t1)),
        const SizedBox(height: 10),
        Text(
          'Take a photo of your government-issued ID. Your info is encrypted and only seen by our moderation team.',
          style: GoogleFonts.nunito(fontSize: 14, color: AppColors.t2, height: 1.55),
        ),
        const SizedBox(height: 40),
        _CaptureButton(
          icon: Icons.credit_card_rounded,
          label: 'Take ID photo',
          sublabel: 'Passport, driver\'s license, or national ID',
          onTap: onCapture,
        ),
        if (error != null) ...[
          const SizedBox(height: 16),
          _ErrorBanner(error!),
        ],
      ],
    );
  }
}

// ── Step 2: Selfie + submit ──────────────────────────────

class _SelfieStep extends StatelessWidget {
  final File? selfieFile;
  final VoidCallback onCapture;
  final VoidCallback? onSubmit;
  final String? error;
  const _SelfieStep({
    required this.selfieFile,
    required this.onCapture,
    this.onSubmit,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        const _ProgressDots(current: 1),
        const SizedBox(height: 32),
        Text('Now take a selfie',
            style: GoogleFonts.nunito(
                fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.t1)),
        const SizedBox(height: 10),
        Text(
          'Look directly at the camera with good lighting. We\'ll compare this to your ID.',
          style: GoogleFonts.nunito(fontSize: 14, color: AppColors.t2, height: 1.55),
        ),
        const SizedBox(height: 32),
        if (selfieFile != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.file(selfieFile!, height: 200, width: double.infinity,
                fit: BoxFit.cover),
          )
        else
          _CaptureButton(
            icon: Icons.face_rounded,
            label: 'Take selfie',
            sublabel: 'Face clearly visible, no sunglasses',
            onTap: onCapture,
          ),
        if (selfieFile != null) ...[
          const SizedBox(height: 12),
          GestureDetector(
            onTap: onCapture,
            child: Text('Retake',
                style: GoogleFonts.nunito(
                    fontSize: 13, color: AppColors.cyan,
                    fontWeight: FontWeight.w600)),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 12),
          _ErrorBanner(error!),
        ],
        const Spacer(),
        GradientButton(
          label: 'Submit for review',
          height: 54,
          onPressed: onSubmit,
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ── Step 3: Uploading ────────────────────────────────────

class _SubmittingStep extends StatelessWidget {
  final double progress;
  const _SubmittingStep({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 60),
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [AppColors.cyan, AppColors.violet],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: neonGlow(AppColors.cyan, intensity: 0.4),
          ),
          child: const Icon(Icons.cloud_upload_rounded,
              color: Colors.white, size: 36),
        ),
        const SizedBox(height: 28),
        Text('Uploading…',
            style: GoogleFonts.nunito(
                fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.t1)),
        const SizedBox(height: 20),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: AppColors.surface,
            valueColor: const AlwaysStoppedAnimation(AppColors.cyan),
          ),
        ),
        const SizedBox(height: 12),
        Text('${(progress * 100).toInt()}%',
            style: GoogleFonts.nunito(fontSize: 13, color: AppColors.t3)),
      ]),
    );
  }
}

// ── Step 4: Done ─────────────────────────────────────────

class _DoneStep extends StatelessWidget {
  final VoidCallback? onContinue;
  const _DoneStep({this.onContinue});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Spacer(),
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.green.withValues(alpha: 0.12),
            border: Border.all(color: AppColors.green.withValues(alpha: 0.5), width: 2),
          ),
          child: const Icon(Icons.check_rounded, color: AppColors.green, size: 40),
        ),
        const SizedBox(height: 24),
        Text("You're cleared to chat",
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
                fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.t1)),
        const SizedBox(height: 12),
        Text(
          "We'll send you a notification when our team approves your blue checkmark. That usually takes under 6 hours.",
          textAlign: TextAlign.center,
          style: GoogleFonts.nunito(fontSize: 14, color: AppColors.t2, height: 1.6),
        ),
        const Spacer(),
        GradientButton(
          label: 'Start chatting',
          height: 54,
          onPressed: () {
            HapticFeedback.mediumImpact();
            if (onContinue != null) {
              onContinue!();
            } else {
              Navigator.maybePop(context);
            }
          },
        ),
        const SizedBox(height: 36),
      ],
    );
  }
}

// ── Shared widgets ───────────────────────────────────────

class _ProgressDots extends StatelessWidget {
  final int current; // 0-indexed
  const _ProgressDots({required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(2, (i) => Container(
        width: i == current ? 20 : 8,
        height: 8,
        margin: const EdgeInsets.only(right: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          color: i == current ? AppColors.cyan : AppColors.t3.withValues(alpha: 0.4),
        ),
      )),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final VoidCallback onTap;
  const _CaptureButton({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () { HapticFeedback.lightImpact(); onTap(); },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        decoration: BoxDecoration(
          color: AppColors.cyan.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.cyan.withValues(alpha: 0.25),
            width: 1.5,
          ),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: AppColors.cyan, size: 44),
          const SizedBox(height: 12),
          Text(label,
              style: GoogleFonts.nunito(
                  fontSize: 17, fontWeight: FontWeight.w700,
                  color: AppColors.t1)),
          const SizedBox(height: 4),
          Text(sublabel,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 12, color: AppColors.t3)),
        ]),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.nope.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.nope.withValues(alpha: 0.4)),
      ),
      child: Row(children: [
        const Icon(Icons.error_outline_rounded, color: AppColors.nope, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(message,
              style: GoogleFonts.nunito(
                  fontSize: 13, color: AppColors.nope,
                  fontWeight: FontWeight.w500)),
        ),
      ]),
    );
  }
}
