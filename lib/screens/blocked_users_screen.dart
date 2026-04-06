import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});
  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  List<Profile> get _blocked => BlockedUsersStore.blockedProfiles;

  void _unblock(String id) {
    BlockedUsersStore.unblock(id);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            // ── Header ────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 20, 0),
              child: Row(children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: AppColors.t2, size: 20)),
                Expanded(child: Text('Blocked Users',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 20, fontWeight: FontWeight.w800,
                      color: AppColors.t1))),
                const SizedBox(width: 44),
              ]),
            ),

            Expanded(child: _blocked.isEmpty
                ? _buildEmpty()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
                    itemCount: _blocked.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _buildTile(_blocked[i]))),
          ]),
        ),
      ),
    );
  }

  Widget _buildEmpty() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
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
      style: GoogleFonts.spaceGrotesk(
          fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.t2)),
    const SizedBox(height: 6),
    Text('People you block won\'t appear\non your Discover feed.',
      textAlign: TextAlign.center,
      style: GoogleFonts.spaceGrotesk(
          fontSize: 13, color: AppColors.t3, height: 1.5)),
  ]));

  Widget _buildTile(Profile profile) => Container(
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
        child: Text(profile.initial,
          style: GoogleFonts.spaceGrotesk(
              fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.t2))),
      const SizedBox(width: 12),
      // Info
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(profile.name,
          style: GoogleFonts.spaceGrotesk(
              fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.t1)),
        Text('${profile.age} · ${profile.location}',
          style: GoogleFonts.spaceGrotesk(fontSize: 12, color: AppColors.t3)),
      ])),
      // Unblock button
      MicroTapScale(
        onTap: () => _showUnblockConfirm(profile),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.cyan.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4))),
          child: Text('Unblock',
            style: GoogleFonts.spaceGrotesk(
                fontSize: 12, fontWeight: FontWeight.w700,
                color: AppColors.cyan)))),
    ]));

  void _showUnblockConfirm(Profile profile) {
    showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF0D001A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Unblock ${profile.name}?',
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.t1)),
            const SizedBox(height: 10),
            Text('They\'ll be able to appear on your Discover again.',
              textAlign: TextAlign.center,
              style: GoogleFonts.spaceGrotesk(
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
    ).then((confirmed) {
      if (confirmed == true) _unblock(profile.id);
    });
  }
}
