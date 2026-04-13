import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../models/models.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

// ══════════════════════════════════════════════════════════
//  PING SCREEN — stateless display; session lives in MainShell
// ══════════════════════════════════════════════════════════
class PingScreen extends StatelessWidget {
  final Match?                  activeMatch;
  final Duration                remaining;
  final int                     pingCount;
  final List<Message>           chatMessages;
  final void Function(Message)  onMessageSent;
  final VoidCallback            onExtend;
  final VoidCallback            onEnd;
  final VoidCallback?           onGoToDiscover;
  final void Function(Profile)? onBlock;

  const PingScreen({
    super.key,
    required this.activeMatch,
    required this.remaining,
    required this.pingCount,
    required this.chatMessages,
    required this.onMessageSent,
    required this.onExtend,
    required this.onEnd,
    this.onGoToDiscover,
    this.onBlock,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: activeMatch == null
              ? _NoMatchView(onGoToDiscover: onGoToDiscover)
              : _ActiveSessionView(
                  match: activeMatch!,
                  remaining: remaining,
                  pingCount: pingCount,
                  sessionMessages: chatMessages,
                  onMessageSent: onMessageSent,
                  onExtend: onExtend,
                  onEnd: onEnd,
                  onBlock: onBlock,
                ),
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
      boxShadow: [BoxShadow(color: color.withOpacity(0.7), blurRadius: 14)]),
    child: Icon(icon, color: color, size: size));

  Widget _glowText(String char, Color color, double size) => Text(char,
    style: TextStyle(fontSize: size, color: color, shadows: [
      Shadow(color: color, blurRadius: 10),
      Shadow(color: color.withOpacity(0.5), blurRadius: 22),
    ]));

  @override
  Widget build(BuildContext context) {
    final sz = MediaQuery.of(context).size;
    final w = sz.width;
    final h = sz.height;

    return Stack(children: [
      // ── Scattered floating decorations ──────────────────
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

      // ── Main content ────────────────────────────────────
      Column(children: [
        // Header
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

            // ── Big centered pink bolt ───────────────────────
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: _pink.withOpacity(0.7), blurRadius: 40),
                  BoxShadow(color: _pink.withOpacity(0.4), blurRadius: 80),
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
//  ACTIVE SESSION — timer + chat
// ══════════════════════════════════════════════════════════
class _ActiveSessionView extends StatefulWidget {
  final Match                  match;
  final Duration               remaining;
  final int                    pingCount;
  final List<Message>          sessionMessages;
  final void Function(Message) onMessageSent;
  final VoidCallback           onExtend;
  final VoidCallback           onEnd;
  final void Function(Profile)? onBlock;

  const _ActiveSessionView({
    required this.match,
    required this.remaining,
    required this.pingCount,
    required this.sessionMessages,
    required this.onMessageSent,
    required this.onExtend,
    required this.onEnd,
    this.onBlock,
  });

  @override
  State<_ActiveSessionView> createState() => _ActiveSessionViewState();
}

class _ActiveSessionViewState extends State<_ActiveSessionView> {
  final _msgCtrl = TextEditingController();
  final _scroll  = ScrollController();
  final _picker  = ImagePicker();
  bool _typing   = false;

  static const _quickReplies = [
    'Hey! 👋', 'Where are you?', 'Meet at the bar? 🍸',
    'This set is fire 🔥', 'Rooftop later? 🌙',
  ];
  static const _autoReplies = [
    'Near the purple lights 💜', 'Bar in 5? 🍸',
    'The rooftop is incredible rn 🌙', "Let's go!!",
    'This DJ is insane 🔥',
  ];

  @override
  void didUpdateWidget(_ActiveSessionView old) {
    super.didUpdateWidget(old);
    // Scroll to bottom when new messages arrive from MainShell
    if (widget.sessionMessages.length != old.sessionMessages.length) {
      _scrollDown();
    }
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(String text) {
    if (text.trim().isEmpty) return;
    widget.onMessageSent(Message(
      id: DateTime.now().toIso8601String(),
      senderId: 'me',
      text: text.trim(),
      timestamp: DateTime.now()));
    setState(() => _typing = true);
    _msgCtrl.clear();
    _scrollDown();
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      final len = widget.sessionMessages.length;
      widget.onMessageSent(Message(
        id: 'auto_$len',
        senderId: widget.match.profile.id,
        text: _autoReplies[len % _autoReplies.length],
        timestamp: DateTime.now()));
      setState(() => _typing = false);
      _scrollDown();
    });
  }

  void _scrollDown() => Future.delayed(const Duration(milliseconds: 80), () {
    if (_scroll.hasClients) {
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    }
  });

  void _showMediaPicker(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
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
              label: 'Camera',
              color: AppColors.cyan,
              onTap: () {
                Navigator.pop(context);
                _pickMedia(ImageSource.camera, MessageMediaType.image);
              }),
            const SizedBox(width: 10),
            _MediaOption(
              icon: Icons.photo_library_rounded,
              label: 'Photo',
              color: AppColors.magenta,
              onTap: () {
                Navigator.pop(context);
                _pickMedia(ImageSource.gallery, MessageMediaType.image);
              }),
            const SizedBox(width: 10),
            _MediaOption(
              icon: Icons.videocam_rounded,
              label: 'Video',
              color: AppColors.violet,
              onTap: () {
                Navigator.pop(context);
                _pickMedia(ImageSource.gallery, MessageMediaType.video);
              }),
            const SizedBox(width: 10),
            _MediaOption(
              icon: Icons.video_camera_back_rounded,
              label: 'Record',
              color: AppColors.amberGlow,
              onTap: () {
                Navigator.pop(context);
                _pickMedia(ImageSource.camera, MessageMediaType.video);
              }),
          ]),
        ]),
      ),
    );
  }

  Future<void> _pickMedia(ImageSource source, MessageMediaType type) async {
    XFile? file;
    if (type == MessageMediaType.image) {
      file = await _picker.pickImage(
          source: source, imageQuality: 80, maxWidth: 1200);
    } else {
      file = await _picker.pickVideo(
          source: source,
          maxDuration: const Duration(minutes: 2));
    }
    if (file == null || !mounted) return;
    HapticFeedback.mediumImpact();
    widget.onMessageSent(Message(
      id: DateTime.now().toIso8601String(),
      senderId: 'me',
      text: '',
      timestamp: DateTime.now(),
      mediaPath: file.path,
      mediaType: type,
    ));
    _scrollDown();
  }

  void _showEndDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF0D0020),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
            boxShadow: neonGlow(AppColors.nope, intensity: 0.18)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.nope.withOpacity(0.12),
                border: Border.all(color: AppColors.nope.withOpacity(0.35))),
              child: const Icon(Icons.cancel_outlined,
                  color: AppColors.nope, size: 26)),
            const SizedBox(height: 16),
            Text('End this ping?',
              style: GoogleFonts.nunito(
                fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.t1)),
            const SizedBox(height: 10),
            Text(
              'Your session with ${widget.match.profile.name} will end and you won\'t be able to message them after.',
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
                    border: Border.all(color: Colors.white.withOpacity(0.15)),
                    color: Colors.white.withOpacity(0.06)),
                  child: Center(child: Text('Cancel',
                    style: GoogleFonts.nunito(
                      fontSize: 14, fontWeight: FontWeight.w600,
                      color: AppColors.t2)))))),
              const SizedBox(width: 12),
              Expanded(child: MicroTapScale(
                onTap: () { Navigator.pop(ctx); widget.onEnd(); },
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(23),
                    color: AppColors.nope.withOpacity(0.15),
                    border: Border.all(color: AppColors.nope.withOpacity(0.6)),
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

  // ── Timer color based on remaining time ─────────────────
  Color get _timerColor {
    final mins = widget.remaining.inMinutes;
    if (mins > 15) return AppColors.cyan;
    if (mins > 5)  return AppColors.amberGlow;
    return AppColors.magenta;
  }

  String get _timeLabel {
    final m = widget.remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = widget.remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${widget.remaining.inHours > 0 ? '${widget.remaining.inHours}:' : ''}$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Column(children: [
      // ── Session header ──────────────────────────────────
      _buildSessionHeader(),
      const NeonDivider(),

      // ── Chat messages ───────────────────────────────────
      Expanded(child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
        itemCount: widget.sessionMessages.length + (_typing ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (_typing && i == widget.sessionMessages.length) return _buildTyping();
          return _buildBubble(widget.sessionMessages[i]);
        })),

      // ── Quick replies ────────────────────────────────────
      SizedBox(height: 44, child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: _quickReplies.length,
        itemBuilder: (ctx, i) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: MicroTapScale(
            onTap: () => _send(_quickReplies[i]),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.cyan.withOpacity(0.07),
                border: Border.all(color: AppColors.cyan.withOpacity(0.28)),
                borderRadius: BorderRadius.circular(20)),
              child: Text(_quickReplies[i], style: GoogleFonts.nunito(
                fontSize: 12, fontWeight: FontWeight.w600,
                color: AppColors.cyan))))))),

      const SizedBox(height: 8),

      // ── Message input ────────────────────────────────────
      Container(
        padding: EdgeInsets.fromLTRB(14, 10, 14, bottomPad + 16),
        decoration: const BoxDecoration(
          color: Color(0xFF0D0020),
          border: Border(top: BorderSide(color: Color(0x14FFFFFF)))),
        child: Row(children: [
          // Media attach button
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
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.10))),
            child: TextField(
              controller: _msgCtrl,
              style: GoogleFonts.nunito(
                  fontSize: 14, color: AppColors.t1),
              decoration: InputDecoration(
                hintText: 'Transmit a message…',
                hintStyle: GoogleFonts.nunito(
                    fontSize: 14, color: AppColors.t3),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 12)),
              onSubmitted: _send))),
          const SizedBox(width: 10),
          MicroTapScale(
            onTap: () => _send(_msgCtrl.text),
            child: Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppColors.magenta, AppColors.violet],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
                boxShadow: neonGlow(AppColors.magenta, intensity: 0.6)),
              child: const Icon(
                  Icons.send_rounded, color: Colors.white, size: 20))),
        ])),
    ]);
  }

  void _showProfileCard(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProfileCardSheet(
        profile: widget.match.profile,
        onEnd: widget.onEnd,
        onBlock: widget.onBlock == null
            ? null
            : () => widget.onBlock!(widget.match.profile),
      ),
    );
  }

  Widget _buildSessionHeader() {
    final canExtend = widget.pingCount > 0;
    final profile   = widget.match.profile;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: const BoxDecoration(
        color: Color(0xFF0D0020),
        border: Border(bottom: BorderSide(color: Color(0x0DFFFFFF)))),
      child: Column(children: [

        // ── Profile row ──────────────────────────────────
        Row(children: [
          // Tappable photo avatar
          GestureDetector(
            onTap: () => _showProfileCard(context),
            child: Container(
              width: 46, height: 46,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppColors.cyan, AppColors.violet],
                  begin: Alignment.topLeft, end: Alignment.bottomRight)),
              padding: const EdgeInsets.all(2),
              child: ClipOval(
                child: CachedNetworkImage(
                  imageUrl: profile.photoUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: AppColors.surface,
                    alignment: Alignment.center,
                    child: Text(profile.initial,
                      style: GoogleFonts.nunito(
                        fontSize: 16, fontWeight: FontWeight.w700,
                        color: AppColors.cyan))),
                  errorWidget: (_, __, ___) => Container(
                    color: AppColors.surface,
                    alignment: Alignment.center,
                    child: Text(profile.initial,
                      style: GoogleFonts.nunito(
                        fontSize: 16, fontWeight: FontWeight.w700,
                        color: AppColors.cyan))))))),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(profile.name,
              style: GoogleFonts.nunito(
                fontSize: 16, fontWeight: FontWeight.w700,
                color: AppColors.t1)),
            Row(children: [
              Container(
                width: 6, height: 6,
                margin: const EdgeInsets.only(right: 5),
                decoration: BoxDecoration(
                  color: AppColors.green, shape: BoxShape.circle,
                  boxShadow: [BoxShadow(
                    color: AppColors.green.withOpacity(0.8),
                    blurRadius: 5)])),
              Text('In venue now',
                style: GoogleFonts.nunito(
                  fontSize: 11, color: AppColors.green)),
            ]),
          ]),
          const Spacer(),
        ]),

        const SizedBox(height: 14),

        // ── Timer + action row ───────────────────────────
        Row(children: [
          // Timer ring
          _TimerRing(
            remaining: widget.remaining,
            total: const Duration(minutes: 20),
            color: _timerColor,
            size: 52),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_timeLabel,
              style: GoogleFonts.nunito(
                fontSize: 22, fontWeight: FontWeight.w800,
                color: _timerColor,
                shadows: neonTextGlow(_timerColor, intensity: 0.5))),
            Text('session remaining',
              style: GoogleFonts.nunito(
                fontSize: 11, color: AppColors.t3)),
          ]),
          const Spacer(),

          // +15 min chip
          MicroTapScale(
            onTap: canExtend ? widget.onExtend : null,
            child: AnimatedOpacity(
              opacity: canExtend ? 1.0 : 0.35,
              duration: const Duration(milliseconds: 200),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.cyan.withOpacity(0.08),
                  border: Border.all(
                    color: canExtend
                        ? AppColors.cyan.withOpacity(0.5)
                        : Colors.white.withOpacity(0.15),
                    width: 1.2),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: canExtend
                      ? neonGlow(AppColors.cyan, intensity: 0.25)
                      : null),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.bolt_rounded,
                      size: 14, color: AppColors.cyan),
                  const SizedBox(width: 3),
                  Text('+10 min',
                    style: GoogleFonts.nunito(
                      fontSize: 12, fontWeight: FontWeight.w700,
                      color: AppColors.cyan)),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.magenta.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(8)),
                    child: Text('1 ping',
                      style: GoogleFonts.nunito(
                        fontSize: 10, fontWeight: FontWeight.w700,
                        color: AppColors.magenta))),
                ]))),
          ),

          const SizedBox(width: 8),

          // End session button → dialog confirm
          MicroTapScale(
            onTap: () => _showEndDialog(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.nope.withOpacity(0.08),
                border: Border.all(color: AppColors.nope.withOpacity(0.4)),
                borderRadius: BorderRadius.circular(20)),
              child: Text('End',
                style: GoogleFonts.nunito(
                  fontSize: 12, fontWeight: FontWeight.w700,
                  color: AppColors.nope)))),
        ]),
      ]),
    );
  }

  Widget _buildBubble(Message m) {
    final isMe = m.senderId == 'me';
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(20),
      topRight: const Radius.circular(20),
      bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(4),
      bottomRight: isMe ? const Radius.circular(4) : const Radius.circular(20));

    Widget content;
    if (m.hasMedia) {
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
          border: isMe ? null : Border.all(color: Colors.white.withValues(alpha: 0.08)),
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
              alignment: Alignment.center,
              child: Text(widget.match.profile.initial,
                style: GoogleFonts.nunito(
                  fontSize: 11, fontWeight: FontWeight.w700,
                  color: AppColors.cyan))),
            const SizedBox(width: 8),
          ],
          Flexible(child: content),
        ]));
  }

  Widget _buildMediaContent(Message m, bool isMe, BorderRadius radius) {
    final isVideo = m.mediaType == MessageMediaType.video;
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => _FullScreenMediaPage(
          path: m.mediaPath!, isVideo: isVideo))),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(children: [
          // Media preview
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220, maxHeight: 280),
            child: isVideo
                ? _VideoThumbnailWidget(path: m.mediaPath!)
                : Image.file(File(m.mediaPath!),
                    fit: BoxFit.cover,
                    width: 220, height: 200)),
          // Gradient overlay for videos + play button
          if (isVideo)
            Positioned.fill(child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.2),
                    Colors.black.withValues(alpha: 0.45)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter)),
              child: Center(child: Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.55),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.6), width: 2)),
                child: const Icon(Icons.play_arrow_rounded,
                    color: Colors.white, size: 30))))),
          // Neon border for sent media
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

  Widget _buildTyping() => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Container(
        width: 28, height: 28,
        decoration: const BoxDecoration(
            shape: BoxShape.circle, color: AppColors.surface),
        alignment: Alignment.center,
        child: Text(widget.match.profile.initial,
          style: GoogleFonts.nunito(
            fontSize: 11, fontWeight: FontWeight.w700,
            color: AppColors.cyan))),
      const SizedBox(width: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.07),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20), topRight: Radius.circular(20),
            bottomRight: Radius.circular(20),
            bottomLeft: Radius.circular(4)),
          border: Border.all(color: Colors.white.withOpacity(0.08))),
        child: Row(mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) =>
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: Duration(milliseconds: 600 + i * 200),
              builder: (_, v, __) => Container(
                width: 6, height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.cyan.withOpacity(0.3 + 0.7 * v),
                  boxShadow: [BoxShadow(
                    color: AppColors.cyan.withOpacity(0.4 * v),
                    blurRadius: 6)])))))),
    ]));
}

// ══════════════════════════════════════════════════════════
//  MEDIA OPTION BUTTON — in the picker sheet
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
//  VIDEO THUMBNAIL — shows first frame using VideoPlayer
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
//  FULL-SCREEN MEDIA VIEWER
// ══════════════════════════════════════════════════════════
class _FullScreenMediaPage extends StatefulWidget {
  final String path;
  final bool isVideo;
  const _FullScreenMediaPage({required this.path, required this.isVideo});
  @override
  State<_FullScreenMediaPage> createState() => _FullScreenMediaPageState();
}

class _FullScreenMediaPageState extends State<_FullScreenMediaPage> {
  VideoPlayerController? _ctrl;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    if (widget.isVideo) {
      _ctrl = VideoPlayerController.file(File(widget.path))
        ..initialize().then((_) {
          if (mounted) {
            setState(() {});
            _ctrl!.play();
            _playing = true;
          }
        });
      _ctrl!.addListener(() {
        if (mounted) setState(() => _playing = _ctrl!.value.isPlaying);
      });
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        // Media
        Center(child: widget.isVideo
            ? (_ctrl?.value.isInitialized == true
                ? AspectRatio(
                    aspectRatio: _ctrl!.value.aspectRatio,
                    child: VideoPlayer(_ctrl!))
                : const CircularProgressIndicator(color: AppColors.cyan))
            : InteractiveViewer(
                child: Image.file(File(widget.path), fit: BoxFit.contain))),

        // Video controls overlay
        if (widget.isVideo && _ctrl?.value.isInitialized == true)
          Positioned(
            bottom: 48, left: 0, right: 0,
            child: Center(child: GestureDetector(
              onTap: () {
                _playing ? _ctrl!.pause() : _ctrl!.play();
              },
              child: Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.55),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.5), width: 2)),
                child: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white, size: 36))))),

        // Close button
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

class _TimerArcPainter extends CustomPainter {
  final double fraction;
  final Color color;
  const _TimerArcPainter({required this.fraction, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final r  = (size.width - 6) / 2;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);

    // Background track
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2,
      false,
      Paint()
        ..color = Colors.white.withOpacity(0.08)
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round);

    // Foreground arc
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
  const _ProfileCardSheet({required this.profile, this.onEnd, this.onBlock});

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
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.nope.withValues(alpha: 0.12),
                border: Border.all(color: AppColors.nope.withValues(alpha: 0.4))),
              child: const Icon(Icons.block_rounded,
                  color: AppColors.nope, size: 26)),
            const SizedBox(height: 16),
            Text('Block ${profile.name}?',
              style: GoogleFonts.nunito(
                fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.t1)),
            const SizedBox(height: 10),
            Text(
              '${profile.name} won\'t appear on your Discover again. Your session will end immediately.',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 13, color: AppColors.t2, height: 1.5)),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(child: MicroTapScale(
                onTap: () => Navigator.pop(ctx, false),
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15)),
                    color: Colors.white.withValues(alpha: 0.06)),
                  child: Center(child: Text('Cancel',
                    style: GoogleFonts.nunito(
                      fontSize: 14, fontWeight: FontWeight.w600,
                      color: AppColors.t2)))))),
              const SizedBox(width: 12),
              Expanded(child: MicroTapScale(
                onTap: () => Navigator.pop(ctx, true),
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(23),
                    color: AppColors.nope.withValues(alpha: 0.15),
                    border: Border.all(
                        color: AppColors.nope.withValues(alpha: 0.6))),
                  child: Center(child: Text('Block',
                    style: GoogleFonts.nunito(
                      fontSize: 14, fontWeight: FontWeight.w800,
                      color: AppColors.nope)))))),
            ]),
          ]),
        ),
      ),
    ).then((confirmed) {
      if (confirmed == true && context.mounted) {
        Navigator.pop(context); // close the bottom sheet
        onBlock?.call();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;

    return Container(
      height: h * 0.88,
      decoration: const BoxDecoration(
        color: Color(0xFF0A0018),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: Column(children: [
        // Drag handle
        Container(
          width: 40, height: 4,
          margin: const EdgeInsets.only(top: 12, bottom: 0),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(2))),

        // Photo + overlay
        Expanded(child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Stack(fit: StackFit.expand, children: [
            // Photo
            CachedNetworkImage(
              imageUrl: profile.photoUrl,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                color: const Color(0xFF1A0035),
                child: Center(child: Text(profile.initial,
                  style: GoogleFonts.nunito(
                    fontSize: 72, fontWeight: FontWeight.w800,
                    color: AppColors.cyan)))),
              errorWidget: (_, __, ___) => Container(
                color: const Color(0xFF1A0035),
                child: Center(child: Text(profile.initial,
                  style: GoogleFonts.nunito(
                    fontSize: 72, fontWeight: FontWeight.w800,
                    color: AppColors.cyan))))),

            // Bottom gradient
            Positioned.fill(child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.45, 0.78, 1.0],
                  colors: [
                    Colors.transparent,
                    Colors.transparent,
                    const Color(0xFF0A0018).withValues(alpha: 0.82),
                    const Color(0xFF0A0018),
                  ])))),

            // Info overlay
            Positioned(
              bottom: 28, left: 24, right: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Name + age
                  Text('${profile.name}, ${profile.age}',
                    style: GoogleFonts.nunito(
                      fontSize: 34, fontWeight: FontWeight.w900,
                      color: Colors.white,
                      shadows: neonTextGlow(AppColors.magenta, intensity: 0.5))),

                  // Pronouns + location
                  Row(children: [
                    Text(profile.pronouns,
                      style: GoogleFonts.nunito(
                        fontSize: 13, color: Colors.white70)),
                    const SizedBox(width: 10),
                    Container(
                      width: 4, height: 4,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white38)),
                    const SizedBox(width: 10),
                    const Icon(Icons.location_on_rounded,
                      size: 13, color: AppColors.cyan),
                    const SizedBox(width: 3),
                    Text(profile.location,
                      style: GoogleFonts.nunito(
                        fontSize: 13, color: AppColors.cyan)),
                  ]),

                  const SizedBox(height: 10),

                  // Bio
                  Text(profile.bio,
                    style: GoogleFonts.nunito(
                      fontSize: 14, color: Colors.white70, height: 1.45)),

                  const SizedBox(height: 14),

                  // Vibe tags
                  Wrap(spacing: 8, runSpacing: 7,
                    children: profile.tags.map((t) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.magenta.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: AppColors.magenta.withValues(alpha: 0.55))),
                      child: Text(t, style: GoogleFonts.nunito(
                        fontSize: 12, fontWeight: FontWeight.w600,
                        color: AppColors.magenta)))).toList()),

                  // End / Block buttons
                  if (onEnd != null || onBlock != null) ...[
                    const SizedBox(height: 18),
                    Row(children: [
                      // End Session
                      if (onEnd != null)
                        Expanded(child: MicroTapScale(
                          onTap: () {
                            Navigator.pop(context);
                            onEnd!();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.18))),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.cancel_outlined,
                                    color: AppColors.t2, size: 15),
                                const SizedBox(width: 7),
                                Text('End Session',
                                  style: GoogleFonts.nunito(
                                    fontSize: 12, fontWeight: FontWeight.w700,
                                    color: AppColors.t2)),
                              ]),
                          ),
                        )),
                      if (onEnd != null && onBlock != null)
                        const SizedBox(width: 10),
                      // Block & End Session
                      if (onBlock != null)
                        Expanded(child: MicroTapScale(
                          onTap: () => _confirmBlock(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            decoration: BoxDecoration(
                              color: AppColors.nope.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: AppColors.nope.withValues(alpha: 0.45))),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.block_rounded,
                                    color: AppColors.nope, size: 15),
                                const SizedBox(width: 7),
                                Text('Block & End',
                                  style: GoogleFonts.nunito(
                                    fontSize: 12, fontWeight: FontWeight.w700,
                                    color: AppColors.nope)),
                              ]),
                          ),
                        )),
                    ]),
                  ],
                ],
              ),
            ),

            // Close button
            Positioned(
              top: 14, right: 14,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: 0.45),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15))),
                  child: const Icon(Icons.close_rounded,
                      color: Colors.white, size: 18)))),
          ]),
        )),
      ]),
    );
  }
}
