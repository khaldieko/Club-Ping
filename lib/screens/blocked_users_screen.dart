import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_user.dart';
import '../painters/club_painters.dart';
import '../services/moderation_service.dart';
import '../state/discover_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

// ─────────────────────────────────────────────────────────
//  Blocked Users Screen — Phase 9
//  Shows all users the current account has blocked.
//  Reads from the Firestore `blocks` collection (live stream).
// ─────────────────────────────────────────────────────────

/// Streams the AppUser profile for each uid the current user has blocked.
/// Uses `blockedByMeProvider` (uids) then batch-loads their profiles.
final _blockedProfilesProvider = StreamProvider<List<AppUser>>((ref) {
  final blockedUids = ref.watch(blockedByMeProvider).value;
  if (blockedUids == null || blockedUids.isEmpty) {
    return Stream.value([]);
  }

  // Batch-fetch user docs for up to 30 blocked uids (practical limit for UI).
  final uids = blockedUids.take(30).toList();
  return FirebaseFirestore.instance
      .collection('users')
      .where(FieldPath.documentId, whereIn: uids)
      .snapshots()
      .map((snap) => snap.docs
          .map((d) => AppUser.fromFirestore(d))
          .toList()
          ..sort((a, b) => a.displayName.compareTo(b.displayName)));
});

class BlockedUsersScreen extends ConsumerWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilesAsync = ref.watch(_blockedProfilesProvider);

    return AnimatedClubBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            // ── Header ──────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 20, 0),
              child: Row(children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: AppColors.t2, size: 20)),
                Expanded(child: Text('Blocked Users',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                      fontSize: 20, fontWeight: FontWeight.w800,
                      color: AppColors.t1))),
                const SizedBox(width: 44),
              ]),
            ),

            Expanded(child: profilesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.cyan)),
              error: (e, _) => Center(child: Text(
                'Failed to load blocked users.',
                style: GoogleFonts.nunito(color: AppColors.t3))),
              data: (profiles) => profiles.isEmpty
                  ? _buildEmpty()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
                      itemCount: profiles.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _BlockedTile(
                        user: profiles[i],
                        onUnblock: () =>
                            _confirmUnblock(context, ref, profiles[i]),
                      )),
            )),
          ]),
        ),
      ),
    );
  }

  Widget _buildEmpty() => Center(child: Column(
      mainAxisSize: MainAxisSize.min, children: [
    Container(
      width: 72, height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.t3.withValues(alpha: 0.08),
        border: Border.all(color: AppColors.t3.withValues(alpha: 0.2))),
      child: const Icon(Icons.check_circle_outline_rounded,
          color: AppColors.t3, size: 32)),
    const SizedBox(height: 16),
    Text('No blocked users',
      style: GoogleFonts.nunito(
          fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.t2)),
    const SizedBox(height: 6),
    Text('People you block won\'t appear\non your Discover feed.',
      textAlign: TextAlign.center,
      style: GoogleFonts.nunito(
          fontSize: 13, color: AppColors.t3, height: 1.5)),
  ]));

  Future<void> _confirmUnblock(
      BuildContext context, WidgetRef ref, AppUser user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF0D001A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Unblock ${user.displayName}?',
              style: GoogleFonts.nunito(
                  fontSize: 18, fontWeight: FontWeight.w800,
                  color: AppColors.t1)),
            const SizedBox(height: 10),
            Text('They\'ll be able to appear on your Discover again.',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                  fontSize: 13, color: AppColors.t2, height: 1.5)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: GhostButton(
                label: 'Cancel',
                onPressed: () => Navigator.pop(ctx, false))),
              const SizedBox(width: 12),
              Expanded(child: GradientButton(
                label: 'Unblock',
                height: 46,
                onPressed: () => Navigator.pop(ctx, true))),
            ]),
          ]),
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await ModerationService.unblockUser(user.uid);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not unblock. Try again.',
            style: GoogleFonts.nunito(color: Colors.white)),
        backgroundColor: AppColors.nope,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }
}

// ── Blocked user tile ────────────────────────────────────────
class _BlockedTile extends StatelessWidget {
  final AppUser user;
  final VoidCallback onUnblock;
  const _BlockedTile({required this.user, required this.onUnblock});

  @override
  Widget build(BuildContext context) {
    final initial = user.displayName.isNotEmpty
        ? user.displayName[0].toUpperCase()
        : '?';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08))),
      child: Row(children: [
        // Avatar
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surface,
            border: Border.all(color: Colors.white.withValues(alpha: 0.1))),
          alignment: Alignment.center,
          child: user.photoUrl.isNotEmpty
              ? ClipOval(child: Image.network(
                  user.photoUrl,
                  width: 46, height: 46, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Text(initial,
                    style: GoogleFonts.nunito(
                        fontSize: 18, fontWeight: FontWeight.w700,
                        color: AppColors.t2))))
              : Text(initial,
                  style: GoogleFonts.nunito(
                      fontSize: 18, fontWeight: FontWeight.w700,
                      color: AppColors.t2))),
        const SizedBox(width: 12),
        // Info
        Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(user.displayName,
            style: GoogleFonts.nunito(
                fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.t1)),
          Text('${user.age > 0 ? '${user.age} · ' : ''}Blocked',
            style: GoogleFonts.nunito(fontSize: 12, color: AppColors.t3)),
        ])),
        // Unblock button
        MicroTapScale(
          onTap: onUnblock,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.cyan.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4))),
            child: Text('Unblock',
              style: GoogleFonts.nunito(
                  fontSize: 12, fontWeight: FontWeight.w700,
                  color: AppColors.cyan)))),
      ]),
    );
  }
}
