import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';

// ─────────────────────────────────────────────────────────────
//  VERIFICATION SCREEN — v2 light theme
//  Upload ID + selfie for manual founder approval
// ─────────────────────────────────────────────────────────────

class VerificationScreen extends StatefulWidget {
  final bool fromSignup;
  const VerificationScreen({super.key, this.fromSignup = false});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  File? _idImage;
  File? _selfieImage;
  bool _uploading = false;
  String? _error;
  final _picker = ImagePicker();

  Future<void> _pick(bool isId) async {
    final f = await _picker.pickImage(source: ImageSource.gallery);
    if (f != null) {
      setState(() {
        isId ? _idImage = File(f.path) : _selfieImage = File(f.path);
        _error = null;
      });
    }
  }

  Future<void> _upload() async {
    if (_idImage == null || _selfieImage == null) return;
    setState(() { _uploading = true; _error = null; });
    try {
      final uid     = FirebaseAuth.instance.currentUser!.uid;
      final storage = FirebaseStorage.instance;
      final idRef   = storage.ref('verifications/$uid/id.jpg');
      final selRef  = storage.ref('verifications/$uid/selfie.jpg');

      await idRef.putFile(_idImage!);
      await selRef.putFile(_selfieImage!);

      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'verified'           : false,
        'pendingVerification': true,
        'idUrl'              : await idRef.getDownloadURL(),
        'selfieUrl'          : await selRef.getDownloadURL(),
      }, SetOptions(merge: true));

      if (mounted) _goToApp();
    } catch (e) {
      setState(() => _error = 'Upload failed: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _goToApp() =>
      Navigator.of(context).popUntil((r) => r.isFirst);

  double get _progress {
    if (_idImage != null && _selfieImage != null) return 1.0;
    if (_idImage != null || _selfieImage != null) return 0.5;
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  if (!widget.fromSignup)
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: softShadow,
                        ),
                        child: const Icon(Icons.chevron_left_rounded,
                            color: AppColors.textPrimary, size: 24),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Verify Identity',
                      style: GoogleFonts.dmSans(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (widget.fromSignup)
                    GestureDetector(
                      onTap: _goToApp,
                      child: Text(
                        'Skip for now',
                        style: GoogleFonts.dmSans(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Progress bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: _progress,
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                  minHeight: 4,
                ),
              ),
            ),

            // ── Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      'Safety first.\nGet the verified badge.',
                      style: GoogleFonts.dmSans(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Founder approves within 24 hours.',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 28),

                    _UploadCard(
                      label: 'ID Photo',
                      sublabel: 'Driver License or Passport',
                      file: _idImage,
                      onTap: () => _pick(true),
                    ),
                    const SizedBox(height: 16),
                    _UploadCard(
                      label: 'Selfie',
                      sublabel: 'Hold ID for faster approval',
                      file: _selfieImage,
                      onTap: () => _pick(false),
                    ),

                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.nope.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppColors.nope.withValues(alpha: 0.2)),
                        ),
                        child: Text(
                          _error!,
                          style: GoogleFonts.dmSans(
                              color: AppColors.nope, fontSize: 13),
                        ),
                      ),
                    ],

                    const SizedBox(height: 28),

                    _uploading
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                              strokeWidth: 2,
                            ),
                          )
                        : GestureDetector(
                            onTap: (_idImage != null && _selfieImage != null)
                                ? _upload
                                : null,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: double.infinity,
                              height: 56,
                              decoration: BoxDecoration(
                                gradient: (_idImage != null &&
                                        _selfieImage != null)
                                    ? brandGradient
                                    : null,
                                color: (_idImage == null ||
                                        _selfieImage == null)
                                    ? AppColors.border
                                    : null,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: (_idImage != null &&
                                        _selfieImage != null)
                                    ? glowShadow(AppColors.primary,
                                        intensity: 0.6)
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Submit for Approval',
                                style: GoogleFonts.dmSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: (_idImage != null &&
                                          _selfieImage != null)
                                      ? Colors.white
                                      : AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),

                    if (widget.fromSignup) ...[
                      const SizedBox(height: 16),
                      Center(
                        child: GestureDetector(
                          onTap: _goToApp,
                          child: Text(
                            'Skip for now — enter the app',
                            style: GoogleFonts.dmSans(
                              color: AppColors.textMuted,
                              fontSize: 13,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Upload card ───────────────────────────────────────────
class _UploadCard extends StatelessWidget {
  final String label;
  final String sublabel;
  final File? file;
  final VoidCallback onTap;

  const _UploadCard({
    required this.label,
    required this.sublabel,
    required this.file,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: file != null ? AppColors.primary : AppColors.border,
            width: file != null ? 2 : 1.5,
          ),
          boxShadow: file != null
              ? glowShadow(AppColors.primary, intensity: 0.3)
              : softShadow,
        ),
        child: file != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.file(file!, fit: BoxFit.cover,
                    width: double.infinity),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add_photo_alternate_outlined,
                        color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    label,
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    sublabel,
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
