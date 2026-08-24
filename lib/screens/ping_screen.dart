import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../models/models.dart';
import '../painters/club_painters.dart';
import '../services/chat_service.dart';
import '../services/moderation_service.dart';
import '../state/chat_provider.dart';
import '../state/current_user_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

// ══════════════════════════════════════════════════════════
//  PING SCREEN — ConsumerStatefulWidget
//  Reads live session + messages from Riverpod providers.
//  Spec: BUILD_GUIDE.md §7.7
// ══════════════════════════════════════════════════════════
class PingScreen extends ConsumerStatefulWidget {
  final VoidCallback? onGoToDiscover;

  const PingScreen({super.key, this.onGoToDiscover});

  @override
  ConsumerState<PingScreen> createState() => _PingScreenState();
}

class _PingScreenState extends ConsumerState<PingScreen> {
  @override
  Widget build(BuildContext context) {
    final hasSession = ref.watch(hasActiveChatProvider);

    return AnimatedClubBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: hasSession
              ? _ActiveSessionView(onGoToDiscover: widget.onGoToDiscover)
              : _NoMatchView(onGoToDiscover: widget.onGoToDiscover),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  EMPTY STATE — no active session
// ══════════════════════════════════════════════════════════
class _NoMatchView extends StatefulWidget {
  final VoidCallback? onGoToDiscover;
  const _NoMatchView({this.onGoToDiscover});
  @override
  State<_NoMatchView> createState() => _NoMatchViewState();
}

class _NoMatchViewState extends State<_NoMatchView> {

  static const _cyan    = Color(0xFF44DDFF);
  static const _pink    = Color(0xFFFF44BB);
  static const _purple  = Color(0xFFBB44FF);
  static const _gold    = Color(0xFFFFDD44);

  Widget _pos(double fx, double fy, Widget child) => Positioned(
    left: fx, top: fy, child: child);

  Widget _glowIcon(IconData icon, Color color, double size) => Container(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: color.withValues(alpha: 0.7), blurRadius: 14)]),
    child: Icon(icon, color: color, size: size));

  Widget _glowText(String char, Color color, double size) => Text(char,
    style: TextStyle(fontSize: size, color: color, shadows: [
      Shadow(color: color, blurRadius: 10),
      Shadow(color: color.withValues(alpha: 0.5), blurRadius: 22),
    ]));

  @override
  Widget build(BuildContext context) {
    final sz = MediaQuery.of(context).size;
    final w = sz.width;
    final h = sz.height;

    return Stack(children: [
      _pos(w*0.12, h*0.19, _glowIcon(Icons.favorite_border, _pink,   24)),
      _pos(w*0.38, h*0.24, _glowIcon(Icons.favorite_border, _cyan,   16)),
      _pos(w*0.78, h*0.36, _glowIcon(Icons.favorite_border, _pink,   20)),
      _pos(w*0.78, h*0.70, _glowIcon(Icons.favorite_border, _purple, 16)),
      _pos(w*0.70, h*0.14, _glowIcon(Icons.bolt_rounded,    _cyan,   30)),
      _pos(w*0.08, h*0.70, _glowIcon(Icons.bolt_rounded,    _pink,   26)),
      _pos(w*0.10, h*0.43, _glowIcon(Icons.local_bar,       _cyan,   22)),
      _pos(w*0.72, h*0.43, _glowIcon(Icons.local_bar,       _cyan,   20)),
      _pos(w*0.25, h*0.37, _glowText('✦', _gold, 14)),
      _pos(w*0.66, h*0.29, _glowText('✦', _gold, 12)),
      _pos(w*0.57, h*0.21, _glowText('✦', _gold, 10)),
      _pos(w*0.82, h*0.52, _glowText('✦', _gold, 10)),

      Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Row(children: [
            Text('ping', style: GoogleFonts.badScript(
              fontSize: 28, color: Colors.white,
              shadows: const [
                Shadow(color: Color(0xFF003EAA), blurRadius: 140),
                Shadow(color: Color(0xFF0066DD), blurRadius: 100),
                Shadow(color: Color(0xFF0099FF), blurRadius: 70),
                Shadow(color: Color(0xFF33BBFF), blurRadius: 40),
                Shadow(color: Color(0xFF77DDFF), blurRadius: 18),
                Shadow(color: Color(0xFFBBEEFF), blurRadius: 7),
                Shadow(color: Color(0xFFAAEEFF), blurRadius: 4),
                Shadow(color: Colors.white,      blurRadius: 1),
              ])),
          ]),
        ),

        Expanded(child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: _pink.withValues(alpha: 0.7), blurRadius: 40),
                  BoxShadow(color: _pink.withValues(alpha: 0.4), blurRadius: 80),
                ]),
              child: const Icon(Icons.bolt_rounded, color: _pink, size: 110)),
            const SizedBox(height: 24),
            Text('No Ping Yet',
              style: GoogleFonts.nunito(
                fontSize: 28, fontWeight: FontWeight.w900,
                color: Colors.white, letterSpacing: -0.3)),
            const SizedBox(height: 12),
            Text(
              'Head to Discover to find\nyour ping for tonight',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 15, color: AppColors.t2, height: 1.6)),
            const SizedBox(height: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: GradientButton(
                label: "Find Tonight's Ping  ⚡",
                onPressed: widget.onGoToDiscover ?? () {},
                gradient: const LinearGradient(
                  colors: [AppColors.magenta, AppColors.violet],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight),
                glowColor: AppColors.magenta),
            ),
          ],
        )),
      ]),
    ]);
  }
}

// ══════════════════════════════════════════════════════════
//  ACTIVE SESSION — timer + real Firebase chat
// ══════════════════════════════════════════════════════════
class _ActiveSessionView extends ConsumerStatefulWidget {
  final VoidCallback? onGoToDiscover;
  const _ActiveSessionView({this.onGoToDiscover});

  @override
  ConsumerState<_ActiveSessionView> createState() => _ActiveSessionViewState();
}

class _ActiveSessionViewState extends ConsumerState<_ActiveSessionView> {
  final _msgCtrl    = TextEditingController();
  final _scroll     = ScrollController();
  Timer? _ticker;
  bool _isExtending  = false;
  bool _autoEndCalled = false; // guard: call endSession once when client timer hits 0
  double? _uploadProgress; // null = not uploading; 0.0–1.0 = in progress

  static const _quickReplies = [
    'Hey! 👋', 'Where are you?', 'Meet at the bar? 🍸',
    'This set is fire 🔥', 'Rooftop later? 🌙',
  ];

  @override
  void initState() {
    super.initState();
    // Tick every second so the countdown display updates.
    // Also auto-ends the session when the client-side timer hits 0,
    // acting as a safety net when the scheduled CF expirer is offline.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (!_autoEndCalled) {
        final session = ref.read(activeChatSessionProvider).value;
        if (session != null &&
            session.state == ChatSessionState.active &&
            session.remaining == Duration.zero) {
          _autoEndCalled = true;
          _end(session.id);
        }
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _msgCtrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollDown() => Future.delayed(const Duration(milliseconds: 80), () {
    if (_scroll.hasClients) {
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    }
  });

  Future<void> _send(String text, String sessionId) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    // Guard: don't attempt writes to an ended session.
    final session = ref.read(activeChatSessionProvider).value;
    if (session == null || !session.isActive) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Session has ended.',
              style: GoogleFonts.nunito(color: Colors.white)),
          backgroundColor: AppColors.nope,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ));
      }
      return;
    }

    _msgCtrl.clear();
    HapticFeedback.lightImpact();
    try {
      await ChatService.sendMessage(sessionId: sessionId, text: trimmed);
      _scrollDown();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to send. Try again.',
              style: GoogleFonts.nunito(color: Colors.white)),
          backgroundColor: AppColors.nope,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  Future<void> _extend(String sessionId) async {
    HapticFeedback.mediumImpact();
    setState(() => _isExtending = true);
    try {
      await ChatService.extendSession(sessionId);
    } catch (e) {
      if (mounted) {
        final msg = e.toString().contains('Insufficient')
            ? 'Not enough pings to extend!'
            : 'Could not extend session.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(msg, style: GoogleFonts.nunito(color: Colors.white)),
          backgroundColor: AppColors.nope,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _isExtending = false);
    }
  }

  Future<void> _end(String sessionId) async {
    try {
      await ChatService.endSession(sessionId);
      // MainShell's ref.listen detects the state change and shows radar prompt
    } on FirebaseFunctionsException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.message ?? 'Could not end session (${e.code})',
            style: GoogleFonts.nunito(color: Colors.white)),
        backgroundColor: AppColors.nope,
        behavior: SnackBarBehavior.floating,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not end session. Try again.',
            style: GoogleFonts.nunito(color: Colors.white)),
        backgroundColor: AppColors.nope,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  Future<void> _pickAndSendMedia(
    String sessionId,
    ImageSource source,
    bool isVideo,
  ) async {
    final picker = ImagePicker();
    XFile? file;
    if (isVideo) {
      file = await picker.pickVideo(source: source);
    } else {
      file = await picker.pickImage(source: source, imageQuality: 80);
    }
    if (file == null || !mounted) return;

    final mediaType = isVideo ? MediaType.video : MediaType.image;
    setState(() => _uploadProgress = 0.0);
    try {
      await ChatService.sendMediaMessage(
        sessionId: sessionId,
        file: File(file.path),
        mediaType: mediaType,
        onProgress: (p) {
          if (mounted) setState(() => _uploadProgress = p);
        },
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Upload failed. Try again.',
            style: GoogleFonts.nunito(color: Colors.white)),
        backgroundColor: AppColors.nope,
        behavior: SnackBarBehavior.floating,
      ));
    } finally {
      if (mounted) setState(() => _uploadProgress = null);
    }
  }

  void _showMediaPicker(BuildContext context) {
    final session = ref.read(activeChatSessionProvider).value;
    if (session == null) return;
    final sessionId = session.id;

    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        decoration: const BoxDecoration(
          color: Color(0xFF0D0020),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: Color(0x14FFFFFF)))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 36, height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(2))),
          Text('Share Media', style: GoogleFonts.nunito(
            fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.t1)),
          const SizedBox(height: 16),
          Row(children: [
            _MediaOption(
              icon: Icons.camera_alt_rounded,
              label: 'Camera', color: AppColors.cyan,
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickAndSendMedia(sessionId, ImageSource.camera, false);
              }),
            const SizedBox(width: 10),
            _MediaOption(
              icon: Icons.photo_library_rounded,
              label: 'Photo', color: AppColors.magenta,
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickAndSendMedia(sessionId, ImageSource.gallery, false);
              }),
            const SizedBox(width: 10),
            _MediaOption(
              icon: Icons.videocam_rounded,
              label: 'Video', color: AppColors.violet,
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickAndSendMedia(sessionId, ImageSource.gallery, true);
              }),
            const SizedBox(width: 10),
            _MediaOption(
              icon: Icons.video_camera_back_rounded,
              label: 'Record', color: AppColors.amberGlow,
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickAndSendMedia(sessionId, ImageSource.camera, true);
              }),
          ]),
        ]),
      ),
    );
  }

  void _showEndDialog(BuildContext context, ChatSession session, AppUser? partner) {
    final name = partner?.displayName ?? 'your match';
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF0D0020),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            boxShadow: neonGlow(AppColors.nope, intensity: 0.18)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.nope.withValues(alpha: 0.12),
                border: Border.all(color: AppColors.nope.withValues(alpha: 0.35))),
              child: const Icon(Icons.cancel_outlined,
                  color: AppColors.nope, size: 26)),
            const SizedBox(height: 16),
            Text('End this ping?',
              style: GoogleFonts.nunito(
                fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.t1)),
            const SizedBox(height: 10),
            Text(
              'Your session with $name will end and you won\'t be able to message them after.',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 13, color: AppColors.t2, height: 1.5)),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(child: MicroTapScale(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                    color: Colors.white.withValues(alpha: 0.06)),
                  child: Center(child: Text('Cancel',
                    style: GoogleFonts.nunito(
                      fontSize: 14, fontWeight: FontWeight.w600,
                      color: AppColors.t2)))))),
              const SizedBox(width: 12),
              Expanded(child: MicroTapScale(
                onTap: () { Navigator.pop(ctx); _end(session.id); },
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(23),
                    color: AppColors.nope.withValues(alpha: 0.15),
                    border: Border.all(color: AppColors.nope.withValues(alpha: 0.6)),
                    boxShadow: neonGlow(AppColors.nope, intensity: 0.3)),
                  child: Center(child: Text('End Session',
                    style: GoogleFonts.nunito(
                      fontSize: 14, fontWeight: FontWeight.w800,
                      color: AppColors.nope)))))),
            ]),
          ]),
        ),
      ),
    );
  }

  void _showProfileCard(BuildContext context, AppUser? partner, ChatSession session) {
    if (partner == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProfileCardSheet(
        profile: Profile.fromAppUser(partner),
        onEnd:   () => _end(session.id),
        onBlock: () => _blockPartner(partner, session.id),
        onReport: () => _showReportSheet(context, partner.uid),
      ),
    );
  }

  Future<void> _blockPartner(AppUser partner, String sessionId) async {
    try {
      await ModerationService.blockUser(partner.uid);
      // Session will be force-ended server-side; onChatSessionEnd handles cleanup.
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not block user. Try again.',
            style: GoogleFonts.nunito(color: Colors.white)),
        backgroundColor: AppColors.nope,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  void _showReportSheet(BuildContext context, String targetUid) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ReportSheet(targetUid: targetUid),
    );
  }

  Color _timerColor(Duration remaining) {
    final mins = remaining.inMinutes;
    if (mins > 15) return AppColors.cyan;
    if (mins > 5)  return AppColors.amberGlow;
    return AppColors.magenta;
  }

  String _timeLabel(Duration remaining) {
    final m = remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${remaining.inHours > 0 ? '${remaining.inHours}:' : ''}$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final session  = ref.watch(activeChatSessionProvider).value;
    final messages = ref.watch(chatMessagesProvider).value ?? [];
    final pings    = ref.watch(pingBalanceProvider);
    final partner  = ref.watch(matchPartnerProvider).value;
    final myUid    = ref.watch(currentUidProvider) ?? '';

    // Scroll to bottom when new messages arrive via stream
    ref.listen(chatMessagesProvider, (prev, next) {
      final prevLen = prev?.value?.length ?? 0;
      final nextLen = next.value?.length ?? 0;
      if (nextLen > prevLen) _scrollDown();
    });

    // Guard: if session disappeared, nothing to show (PingScreen handles routing)
    if (session == null) return const SizedBox.shrink();

    final remaining  = session.remaining;
    final timerColor = _timerColor(remaining);
    final canExtend  = pings > 0 && !_isExtending;
    final bottomPad  = MediaQuery.of(context).padding.bottom;
    final partnerInitial = partner?.displayName.isNotEmpty == true
        ? partner!.displayName[0].toUpperCase()
        : '?';
    final partnerName    = partner?.displayName ?? '...';
    final partnerPhoto   = partner?.photoUrl ?? '';

    return Column(children: [
      // ── Session header ──────────────────────────────────
      _buildSessionHeader(
        context: context,
        session: session,
        partner: partner,
        partnerName: partnerName,
        partnerPhoto: partnerPhoto,
        partnerInitial: partnerInitial,
        remaining: remaining,
        timerColor: timerColor,
        canExtend: canExtend,
      ),
      const NeonDivider(),

      // ── Chat messages ───────────────────────────────────
      Expanded(child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
        itemCount: messages.length,
        itemBuilder: (ctx, i) =>
            _buildBubble(messages[i], myUid, partnerInitial, partnerPhoto),
      )),

      // ── Quick replies ────────────────────────────────────
      SizedBox(height: 44, child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: _quickReplies.length,
        itemBuilder: (ctx, i) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: MicroTapScale(
            onTap: () => _send(_quickReplies[i], session.id),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.cyan.withValues(alpha: 0.07),
                border: Border.all(color: AppColors.cyan.withValues(alpha: 0.28)),
                borderRadius: BorderRadius.circular(20)),
              child: Text(_quickReplies[i], style: GoogleFonts.nunito(
                fontSize: 12, fontWeight: FontWeight.w600,
                color: AppColors.cyan))))))),

      const SizedBox(height: 8),

      // ── Upload progress bar (shown while media is uploading) ────
      if (_uploadProgress != null)
        LinearProgressIndicator(
          value: _uploadProgress,
          backgroundColor: Colors.white.withValues(alpha: 0.08),
          color: AppColors.cyan,
          minHeight: 2,
        ),

      // ── Message input ────────────────────────────────────
      Container(
        padding: EdgeInsets.fromLTRB(14, 10, 14, bottomPad + 16),
        decoration: const BoxDecoration(
          color: Color(0xFF0D0020),
          border: Border(top: BorderSide(color: Color(0x14FFFFFF)))),
        child: Row(children: [
          MicroTapScale(
            onTap: () => _showMediaPicker(context),
            child: Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(21),
                border: Border.all(color: Colors.white.withValues(alpha: 0.10))),
              child: const Icon(Icons.add_rounded,
                  color: AppColors.t2, size: 22))),
          const SizedBox(width: 8),
          Expanded(child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10))),
            child: TextField(
              controller: _msgCtrl,
              style: GoogleFonts.nunito(fontSize: 14, color: AppColors.t1),
              decoration: InputDecoration(
                hintText: 'Transmit a message…',
                hintStyle: GoogleFonts.nunito(fontSize: 14, color: AppColors.t3),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 12)),
              onSubmitted: (t) => _send(t, session.id)))),
          const SizedBox(width: 10),
          MicroTapScale(
            onTap: () => _send(_msgCtrl.text, session.id),
            child: Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppColors.magenta, AppColors.violet],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
                boxShadow: neonGlow(AppColors.magenta, intensity: 0.6)),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 20))),
        ])),
    ]);
  }

  Widget _buildSessionHeader({
    required BuildContext context,
    required ChatSession session,
    required AppUser? partner,
    required String partnerName,
    required String partnerPhoto,
    required String partnerInitial,
    required Duration remaining,
    required Color timerColor,
    required bool canExtend,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: const BoxDecoration(
        color: Color(0xFF0D0020),
        border: Border(bottom: BorderSide(color: Color(0x0DFFFFFF)))),
      child: Column(children: [
        // ── Profile row ────────────────────────────────────
        Row(children: [
          GestureDetector(
            onTap: () => _showProfileCard(context, partner, session),
            child: Container(
              width: 46, height: 46,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppColors.cyan, AppColors.violet],
                  begin: Alignment.topLeft, end: Alignment.bottomRight)),
              padding: const EdgeInsets.all(2),
              child: ClipOval(
                child: partnerPhoto.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: partnerPhoto,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => _avatarFallback(partnerInitial),
                        errorWidget: (_, __, ___) => _avatarFallback(partnerInitial))
                    : _avatarFallback(partnerInitial)))),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(partnerName,
                style: GoogleFonts.nunito(
                  fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.t1)),
              if (partner?.verified == true) ...[
                const SizedBox(width: 4),
                const Icon(Icons.verified_rounded,
                    color: AppColors.cyan, size: 14),
              ],
            ]),
            Row(children: [
              Container(
                width: 6, height: 6,
                margin: const EdgeInsets.only(right: 5),
                decoration: BoxDecoration(
                  color: AppColors.green, shape: BoxShape.circle,
                  boxShadow: [BoxShadow(
                    color: AppColors.green.withValues(alpha: 0.8), blurRadius: 5)])),
              Text('In venue now',
                style: GoogleFonts.nunito(fontSize: 11, color: AppColors.green)),
            ]),
          ]),
          const Spacer(),
        ]),

        const SizedBox(height: 14),

        // ── Timer + action row ─────────────────────────────
        Row(children: [
          _TimerRing(
            remaining: remaining,
            total: const Duration(minutes: 20),
            color: timerColor,
            size: 52),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_timeLabel(remaining),
              style: GoogleFonts.nunito(
                fontSize: 22, fontWeight: FontWeight.w800,
                color: timerColor,
                shadows: neonTextGlow(timerColor, intensity: 0.5))),
            Text('session remaining',
              style: GoogleFonts.nunito(fontSize: 11, color: AppColors.t3)),
          ]),
          const Spacer(),

          // +10 min extend chip
          MicroTapScale(
            onTap: canExtend ? () => _extend(session.id) : null,
            child: AnimatedOpacity(
              opacity: canExtend ? 1.0 : 0.35,
              duration: const Duration(milliseconds: 200),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.cyan.withValues(alpha: 0.08),
                  border: Border.all(
                    color: canExtend
                        ? AppColors.cyan.withValues(alpha: 0.5)
                        : Colors.white.withValues(alpha: 0.15),
                    width: 1.2),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: canExtend
                      ? neonGlow(AppColors.cyan, intensity: 0.25) : null),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  _isExtending
                      ? const SizedBox(width: 14, height: 14,
                          child: CircularProgressIndicator(
                              color: AppColors.cyan, strokeWidth: 2))
                      : const Icon(Icons.bolt_rounded,
                          size: 14, color: AppColors.cyan),
                  const SizedBox(width: 3),
                  Text('+10 min',
                    style: GoogleFonts.nunito(
                      fontSize: 12, fontWeight: FontWeight.w700,
                      color: AppColors.cyan)),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.magenta.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8)),
                    child: Text('1 ping',
                      style: GoogleFonts.nunito(
                        fontSize: 10, fontWeight: FontWeight.w700,
                        color: AppColors.magenta))),
                ]))),
          ),

          const SizedBox(width: 8),

          // End session button
          MicroTapScale(
            onTap: () => _showEndDialog(context, session, partner),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.nope.withValues(alpha: 0.08),
                border: Border.all(color: AppColors.nope.withValues(alpha: 0.4)),
                borderRadius: BorderRadius.circular(20)),
              child: Text('End',
                style: GoogleFonts.nunito(
                  fontSize: 12, fontWeight: FontWeight.w700,
                  color: AppColors.nope)))),
        ]),
      ]),
    );
  }

  Widget _avatarFallback(String initial) => Container(
    color: AppColors.surface,
    alignment: Alignment.center,
    child: Text(initial,
      style: GoogleFonts.nunito(
        fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.cyan)));

  Widget _buildBubble(
    ChatMessage m,
    String myUid,
    String partnerInitial,
    String partnerPhoto,
  ) {
    final isMe = m.senderId == myUid;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(20),
      topRight: const Radius.circular(20),
      bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(4),
      bottomRight: isMe ? const Radius.circular(4) : const Radius.circular(20));

    Widget content;
    if (m.hasMedia && m.mediaUrl != null) {
      content = _buildMediaContent(m, isMe, radius);
    } else {
      content = Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          gradient: isMe ? const LinearGradient(
            colors: [AppColors.magenta, AppColors.violet],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight) : null,
          color: isMe ? null : Colors.white.withValues(alpha: 0.07),
          borderRadius: radius,
          border: isMe ? null
              : Border.all(color: Colors.white.withValues(alpha: 0.08)),
          boxShadow: isMe ? neonGlow(AppColors.magenta, intensity: 0.3) : null),
        child: Text(m.text,
          style: GoogleFonts.nunito(
            fontSize: 14, color: Colors.white, height: 1.4)));
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe) ...[
            Container(
              width: 28, height: 28,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: AppColors.surface),
              clipBehavior: Clip.antiAlias,
              child: partnerPhoto.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: partnerPhoto, fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Center(
                        child: Text(partnerInitial,
                          style: GoogleFonts.nunito(
                            fontSize: 11, fontWeight: FontWeight.w700,
                            color: AppColors.cyan))))
                  : Center(child: Text(partnerInitial,
                      style: GoogleFonts.nunito(
                        fontSize: 11, fontWeight: FontWeight.w700,
                        color: AppColors.cyan)))),
            const SizedBox(width: 8),
          ],
          Flexible(child: content),
        ]));
  }

  Widget _buildMediaContent(ChatMessage m, bool isMe, BorderRadius radius) {
    final isVideo = m.mediaType == MediaType.video;
    return GestureDetector(
      onTap: () {
        // Full-screen view for network images
        if (!isVideo && m.mediaUrl != null) {
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => _NetworkImageFullScreen(url: m.mediaUrl!)));
        }
      },
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220, maxHeight: 280),
            child: isVideo
                ? Container(
                    width: 220, height: 160,
                    color: AppColors.surface,
                    child: const Center(child: Icon(
                        Icons.play_circle_outline_rounded,
                        color: AppColors.cyan, size: 48)))
                : CachedNetworkImage(
                    imageUrl: m.mediaUrl!,
                    fit: BoxFit.cover,
                    width: 220, height: 200)),
          if (isMe)
            Positioned.fill(child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                    color: AppColors.magenta.withValues(alpha: 0.5))))),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  MEDIA OPTION BUTTON
// ══════════════════════════════════════════════════════════
class _MediaOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _MediaOption({
    required this.icon, required this.label,
    required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(child: MicroTapScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 6),
          Text(label, style: GoogleFonts.nunito(
            fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ]),
      ),
    ));
  }
}

// ══════════════════════════════════════════════════════════
//  NETWORK IMAGE FULL SCREEN
// ══════════════════════════════════════════════════════════
class _NetworkImageFullScreen extends StatelessWidget {
  final String url;
  const _NetworkImageFullScreen({required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Center(child: InteractiveViewer(
          child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain))),
        Positioned(
          top: MediaQuery.of(context).padding.top + 12,
          left: 16,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.6),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25))),
              child: const Icon(Icons.close_rounded,
                  color: Colors.white, size: 20)))),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  VIDEO THUMBNAIL — shows first frame (local file, kept for legacy)
// ══════════════════════════════════════════════════════════
class _VideoThumbnailWidget extends StatefulWidget {
  final String path;
  const _VideoThumbnailWidget({required this.path});
  @override
  State<_VideoThumbnailWidget> createState() => _VideoThumbnailWidgetState();
}

class _VideoThumbnailWidgetState extends State<_VideoThumbnailWidget> {
  late VideoPlayerController _ctrl;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _ctrl = VideoPlayerController.file(File(widget.path))
      ..initialize().then((_) {
        if (mounted) setState(() => _ready = true);
      });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return Container(
        width: 220, height: 160,
        color: AppColors.surface,
        child: const Center(child: CircularProgressIndicator(
            color: AppColors.cyan, strokeWidth: 2)));
    }
    return AspectRatio(
      aspectRatio: _ctrl.value.aspectRatio,
      child: VideoPlayer(_ctrl));
  }
}

// ══════════════════════════════════════════════════════════
//  TIMER RING — circular countdown arc
// ══════════════════════════════════════════════════════════
class _TimerRing extends StatelessWidget {
  final Duration remaining;
  final Duration total;
  final Color color;
  final double size;

  const _TimerRing({
    required this.remaining,
    required this.total,
    required this.color,
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    final fraction =
        (remaining.inSeconds / total.inSeconds).clamp(0.0, 1.0);
    return SizedBox(
      width: size, height: size,
      child: CustomPaint(
        painter: _TimerArcPainter(fraction: fraction, color: color)));
  }
}

// ══════════════════════════════════════════════════════════
//  REPORT SHEET — reason picker + optional note
// ══════════════════════════════════════════════════════════
class _ReportSheet extends StatefulWidget {
  final String targetUid;
  const _ReportSheet({required this.targetUid});
  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  ReportReason? _selected;
  bool _submitting = false;

  Future<void> _submit() async {
    if (_selected == null) return;
    setState(() => _submitting = true);
    try {
      await ModerationService.reportUser(
        targetUid: widget.targetUid,
        reason: _selected!,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Report submitted. Thank you.',
            style: GoogleFonts.nunito(color: Colors.white)),
        backgroundColor: const Color(0xFF1A0035),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not submit report. Try again.',
            style: GoogleFonts.nunito(color: Colors.white)),
        backgroundColor: AppColors.nope,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPad + 20),
      decoration: const BoxDecoration(
        color: Color(0xFF0D0020),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: Color(0x14FFFFFF)))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 36, height: 4,
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(2))),
        Text('Report this person',
          style: GoogleFonts.nunito(
            fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.t1)),
        const SizedBox(height: 6),
        Text('What\'s going on?',
          style: GoogleFonts.nunito(fontSize: 13, color: AppColors.t3)),
        const SizedBox(height: 16),
        ...ReportReason.values.map((r) => _ReasonTile(
          reason: r,
          selected: _selected == r,
          onTap: () => setState(() => _selected = r),
        )),
        const SizedBox(height: 16),
        GradientButton(
          label: _submitting ? 'Submitting…' : 'Submit Report',
          height: 50,
          onPressed: (_selected == null || _submitting) ? null : _submit,
        ),
      ]),
    );
  }
}

class _ReasonTile extends StatelessWidget {
  final ReportReason reason;
  final bool selected;
  final VoidCallback onTap;
  const _ReasonTile({
    required this.reason,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.magenta.withValues(alpha: 0.10)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.magenta.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.08),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(children: [
          Expanded(child: Text(reason.label,
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.t1 : AppColors.t2,
            ))),
          if (selected)
            const Icon(Icons.check_circle_rounded,
                color: AppColors.magenta, size: 20),
        ]),
      ),
    );
  }
}

class _TimerArcPainter extends CustomPainter {
  final double fraction;
  final Color color;
  const _TimerArcPainter({required this.fraction, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final r  = (size.width - 6) / 2;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);

    canvas.drawArc(rect, -math.pi / 2, math.pi * 2,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round);

    if (fraction > 0) {
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * fraction,
        false,
        Paint()
          ..color = color
          ..strokeWidth = 4
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..maskFilter =
              MaskFilter.blur(BlurStyle.normal, 3.0 * fraction));
    }
  }

  @override
  bool shouldRepaint(_TimerArcPainter old) =>
      old.fraction != fraction || old.color != color;
}

// ══════════════════════════════════════════════════════════
//  PROFILE CARD SHEET — shown when avatar is tapped in chat
// ══════════════════════════════════════════════════════════
class _ProfileCardSheet extends StatelessWidget {
  final Profile       profile;
  final VoidCallback? onEnd;
  final VoidCallback? onBlock;
  final VoidCallback? onReport;
  const _ProfileCardSheet({
    required this.profile,
    this.onEnd,
    this.onBlock,
    this.onReport,
  });

  void _confirmBlock(BuildContext context) {
    showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF0D0020),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.nope.withValues(alpha: 0.25))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.block_rounded, color: AppColors.nope, size: 36),
            const SizedBox(height: 16),
            Text('Block ${profile.name}?',
              style: GoogleFonts.nunito(
                fontSize: 18, fontWeight: FontWeight.w800,
                color: AppColors.t1)),
            const SizedBox(height: 8),
            Text(
              'They won\'t be able to find you on ClubPing and this session will end.',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 13, color: AppColors.t2, height: 1.5)),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(child: GhostButton(
                label: 'Cancel',
                onPressed: () => Navigator.pop(ctx, false))),
              const SizedBox(width: 12),
              Expanded(child: MicroTapScale(
                onTap: () {
                  Navigator.pop(ctx, true);
                  Navigator.pop(context); // close sheet
                  onBlock?.call();
                },
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(23),
                    color: AppColors.nope.withValues(alpha: 0.15),
                    border: Border.all(color: AppColors.nope.withValues(alpha: 0.6))),
                  child: Center(child: Text('Block',
                    style: GoogleFonts.nunito(
                      fontSize: 14, fontWeight: FontWeight.w800,
                      color: AppColors.nope)))))),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      decoration: const BoxDecoration(
        color: Color(0xFF0D0020),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: Color(0x14FFFFFF)))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 36, height: 4,
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(2))),
        // Avatar
        Container(
          width: 80, height: 80,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [AppColors.cyan, AppColors.violet],
              begin: Alignment.topLeft, end: Alignment.bottomRight)),
          padding: const EdgeInsets.all(3),
          child: ClipOval(child: profile.photoUrl.isNotEmpty
            ? CachedNetworkImage(imageUrl: profile.photoUrl, fit: BoxFit.cover)
            : Container(
                color: AppColors.surface,
                alignment: Alignment.center,
                child: Text(profile.initial,
                  style: GoogleFonts.nunito(
                    fontSize: 28, fontWeight: FontWeight.w700,
                    color: AppColors.cyan))))),
        const SizedBox(height: 12),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Text('${profile.name}, ${profile.age}',
            style: GoogleFonts.nunito(
              fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.t1)),
          if (profile.verified) ...[
            const SizedBox(width: 6),
            const Icon(Icons.verified_rounded,
                color: AppColors.cyan, size: 18),
          ],
        ]),
        if (profile.identityLine.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(profile.identityLine,
            style: GoogleFonts.nunito(fontSize: 13, color: AppColors.t3)),
        ],
        if (profile.bio.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(profile.bio,
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 14, color: AppColors.t2, height: 1.5)),
        ],
        if (profile.tags.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 6,
            children: profile.tags.map((t) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.magenta.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: AppColors.magenta.withValues(alpha: 0.25))),
              child: Text(t,
                style: GoogleFonts.nunito(
                  fontSize: 12, fontWeight: FontWeight.w600,
                  color: AppColors.magenta)))).toList()),
        ],
        const SizedBox(height: 24),
        Row(children: [
          if (onBlock != null)
            Expanded(child: MicroTapScale(
              onTap: () => _confirmBlock(context),
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(23),
                  border: Border.all(
                      color: AppColors.nope.withValues(alpha: 0.4))),
                child: Center(child: Text('Block',
                  style: GoogleFonts.nunito(
                    fontSize: 14, fontWeight: FontWeight.w700,
                    color: AppColors.nope)))))),
          if (onBlock != null) const SizedBox(width: 12),
          Expanded(child: MicroTapScale(
            onTap: () {
              Navigator.pop(context);
              onEnd?.call();
            },
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(23),
                color: Colors.white.withValues(alpha: 0.06),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15))),
              child: Center(child: Text('End Session',
                style: GoogleFonts.nunito(
                  fontSize: 14, fontWeight: FontWeight.w600,
                  color: AppColors.t2)))))),
        ]),
        if (onReport != null) ...[
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () {
              Navigator.pop(context); // close profile sheet first
              onReport!();
            },
            child: Center(child: Text('Report ${profile.name}',
              style: GoogleFonts.nunito(
                fontSize: 13,
                color: AppColors.t3,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.t3,
              ))),
          ),
        ],
      ]),
    );
  }
}
