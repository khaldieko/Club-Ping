// FILE: lib/screens/ping_screen.dart
// Pings Screen v5.5 — "The VIP Bar"
//
// Upgrades from v5:
//   - screenSeed=1 → VIP bar personality (warm amber tint, amber floor glow)
//   - Signature detail: slow-rising bottle-service sparkle particles
//     (using NeonParticle.spawnBottleSparkle) behind the header
//   - Unread badge uses asymNeonGlow for slightly off-center glow
//   - Thread tiles: deeper BackdropFilter (sigmaX/Y=14)
//   - "LIVE" badge uses gold gradient to match VIP bar warmth

import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import 'ping_store_screen.dart';
import '../widgets/widgets.dart';

class PingScreen extends StatefulWidget {
  const PingScreen({super.key});
  @override State<PingScreen> createState() => _PingScreenState();
}

class _PingScreenState extends State<PingScreen>
    with SingleTickerProviderStateMixin {
  Match? _openMatch;

  // Bottle-service sparkle — VIP bar signature
  late AnimationController _sparkleCtrl;
  final List<_SparkMote> _motes = [];

  @override
  void initState() {
    super.initState();
    _sparkleCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 3200))
      ..repeat();
    // Seed 12 motes with staggered phases
    final rng = math.Random(42);
    for (int i = 0; i < 12; i++) {
      _motes.add(_SparkMote(
        x: rng.nextDouble(),
        phase: rng.nextDouble() * math.pi * 2,
        speed: 0.008 + rng.nextDouble() * 0.012,
        size: 1.5 + rng.nextDouble() * 2.5,
        color: [AppColors.gold, AppColors.amberGlow, Colors.white,
                const Color(0xFFFFEEAA)][rng.nextInt(4)],
      ));
    }
  }
  @override void dispose() { _sparkleCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (_openMatch != null) {
      return _ChatView(match: _openMatch!, onBack: () => setState(() => _openMatch = null));
    }

    return AnimatedClubBackground(
      screenSeed: 1, // VIP bar
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(bottom: false, child: Column(children: [
          // Header with bottle-service sparkle
          Stack(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: Row(children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Pings', style: GoogleFonts.spaceGrotesk(
                    fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.t1,
                    letterSpacing: jitteredTracking(20, -0.2),
                    shadows: neonTextGlow(AppColors.gold, intensity: 0.25))),
                  Text('${kMockMatches.length} matches tonight',
                    style: GoogleFonts.spaceGrotesk(fontSize: 13, color: AppColors.t2)),
                ]),
                const Spacer(),
                // Ping store shortcut
                GestureDetector(
                  onTap: () => Navigator.push(context, PageRouteBuilder(
                    pageBuilder: (_, a, __) => const PingStoreScreen(currentPings: 3),
                    transitionsBuilder: (_, a, __, child) => SlideTransition(
                      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
                          .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
                      child: child),
                    transitionDuration: const Duration(milliseconds: 320))),
                  child: const PingCountBadge(count: 3)),
                const SizedBox(width: 10),
                // Gold LIVE badge — VIP bar warmth
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: AppColors.goldGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: neonGlow(AppColors.gold, intensity: 0.45)),
                  child: Text('LIVE', style: GoogleFonts.spaceGrotesk(
                    fontSize: 11, fontWeight: FontWeight.w800,
                    color: Colors.black, letterSpacing: 1.5))),
              ])),
            // Bottle-service sparkle overlay
            Positioned.fill(child: AnimatedBuilder(
              animation: _sparkleCtrl,
              builder: (_, __) => CustomPaint(
                painter: _BottleSparkPainter(_motes, _sparkleCtrl.value)))),
          ]),

          // New matches row
          if (kMockMatches.isNotEmpty) ...[
            Padding(padding: const EdgeInsets.only(left: 20, bottom: 10),
              child: Align(alignment: Alignment.centerLeft,
                child: Text('NEW MATCHES', style: GoogleFonts.spaceGrotesk(
                  fontSize: 11, fontWeight: FontWeight.w700,
                  color: AppColors.t3,
                  letterSpacing: jitteredTracking(21, 1.5))))),
            SizedBox(height: 88, child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: kMockMatches.length,
              itemBuilder: (ctx, i) {
                final m = kMockMatches[i];
                final hasNew = m.messages.isEmpty;
                return Padding(padding: const EdgeInsets.only(right: 16),
                  child: MicroTapScale(
                    onTap: () => setState(() => _openMatch = m),
                    child: Column(children: [
                      Container(width: 62, height: 62,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [AppColors.cyan, AppColors.magenta],
                            begin: Alignment.topLeft, end: Alignment.bottomRight),
                          boxShadow: hasNew ? neonGlow(AppColors.magenta, intensity: 0.6) : null),
                        padding: const EdgeInsets.all(2.5),
                        child: Container(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle, color: AppColors.surface),
                          alignment: Alignment.center,
                          child: Text(m.profile.initial, style: GoogleFonts.spaceGrotesk(
                            fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.cyan)))),
                      const SizedBox(height: 5),
                      Text(m.profile.name, style: GoogleFonts.spaceGrotesk(
                        fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.t2)),
                    ])));
              })),
            const SizedBox(height: 8),
            const NeonDivider(color: AppColors.amberGlow),
            const SizedBox(height: 8),
          ],

          Padding(padding: const EdgeInsets.only(left: 20, bottom: 10),
            child: Align(alignment: Alignment.centerLeft,
              child: Text('MESSAGES', style: GoogleFonts.spaceGrotesk(
                fontSize: 11, fontWeight: FontWeight.w700,
                color: AppColors.t3, letterSpacing: 1.5)))),

          Expanded(child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: kMockMatches.length,
            itemBuilder: (ctx, i) => CardEntranceAnimation(index: i,
              child: _ThreadTile(
                match: kMockMatches[i],
                onTap: () => setState(() => _openMatch = kMockMatches[i]))))),
          const SizedBox(height: 100),
        ])),
      ),
    );
  }
}

// ── Bottle-service sparkle mote ──────────────────────────
class _SparkMote {
  final double x, phase, speed, size;
  final Color color;
  _SparkMote({required this.x, required this.phase,
    required this.speed, required this.size, required this.color});
}

class _BottleSparkPainter extends CustomPainter {
  final List<_SparkMote> motes;
  final double t;
  _BottleSparkPainter(this.motes, this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final W = size.width, H = size.height;
    final p = Paint()..blendMode = BlendMode.screen;
    for (final m in motes) {
      // Rises slowly from bottom, fades near top
      final rise  = ((t * m.speed + m.phase / (math.pi * 2)) % 1.0);
      final y     = H * (1.0 - rise);
      final x     = m.x * W + math.sin(t * 1.3 + m.phase) * 6;
      final alpha = rise < 0.1 ? rise / 0.1 : rise > 0.8 ? (1 - rise) / 0.2 : 1.0;
      final sz    = m.size * (0.6 + alpha * 0.4);
      if (alpha < 0.04) continue;
      p.color = m.color.withOpacity(alpha * 0.55);
      p.maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
      canvas.drawCircle(Offset(x, y), sz, p);
    }
  }
  @override bool shouldRepaint(_BottleSparkPainter old) => old.t != t;
}

// ── Thread tile ───────────────────────────────────────────
class _ThreadTile extends StatelessWidget {
  final Match match;
  final VoidCallback onTap;
  const _ThreadTile({required this.match, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final last = match.lastMessage;
    final hasUnread = match.unreadCount > 0;
    return MicroTapScale(onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        child: ClipRRect(borderRadius: BorderRadius.circular(18),
          child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: hasUnread
                    ? AppColors.magenta.withOpacity(0.08)
                    : Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: hasUnread
                      ? AppColors.magenta.withOpacity(0.4)
                      : Colors.white.withOpacity(0.08),
                  width: hasUnread ? 1.2 : 1),
                boxShadow: hasUnread
                    ? asymNeonGlow(AppColors.magenta, intensity: 0.22,
                        bias: const Offset(-2, 0))
                    : null),
              child: Row(children: [
                Container(width: 52, height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppColors.cyan, AppColors.violet],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                    boxShadow: hasUnread ? neonGlow(AppColors.cyan, intensity: 0.4) : null),
                  padding: const EdgeInsets.all(2),
                  child: Container(
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.surface),
                    alignment: Alignment.center,
                    child: Text(match.profile.initial, style: GoogleFonts.spaceGrotesk(
                      fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.cyan)))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(match.profile.name, style: GoogleFonts.spaceGrotesk(
                      fontSize: 15, fontWeight: FontWeight.w700,
                      color: hasUnread ? AppColors.t1 : AppColors.t1.withOpacity(0.85))),
                    const Spacer(),
                    if (last != null) Text(_fmt(last.timestamp), style: GoogleFonts.spaceGrotesk(
                      fontSize: 11,
                      color: hasUnread ? AppColors.amberGlow : AppColors.t3)),
                  ]),
                  const SizedBox(height: 4),
                  Text(
                    last != null
                        ? (last.senderId == 'me' ? 'You: ${last.text}' : last.text)
                        : 'You matched! Say something 🎉',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 13,
                      color: hasUnread ? AppColors.t2 : AppColors.t3,
                      fontWeight: hasUnread ? FontWeight.w600 : FontWeight.w400),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                ])),
                if (hasUnread) ...[
                  const SizedBox(width: 10),
                  Container(width: 22, height: 22, alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [AppColors.magenta, AppColors.violet],
                        begin: Alignment.topLeft, end: Alignment.bottomRight),
                      boxShadow: neonGlow(AppColors.magenta, intensity: 0.5)),
                    child: Text('${match.unreadCount}', style: GoogleFonts.spaceGrotesk(
                      fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white))),
                ],
              ]))))));
  }
  String _fmt(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }
}

// ══ CHAT VIEW ═════════════════════════════════════════════
class _ChatView extends StatefulWidget {
  final Match match;
  final VoidCallback onBack;
  const _ChatView({required this.match, required this.onBack});
  @override State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final _ctrl   = TextEditingController();
  final _scroll = ScrollController();
  late List<Message> _msgs;
  bool _typing = false;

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
  void initState() { super.initState(); _msgs = List.from(widget.match.messages); }
  @override
  void dispose() { _ctrl.dispose(); _scroll.dispose(); super.dispose(); }

  void _send(String text) {
    if (text.trim().isEmpty) return;
    setState(() {
      _msgs.add(Message(id: DateTime.now().toIso8601String(),
        senderId: 'me', text: text.trim(), timestamp: DateTime.now()));
      _typing = true;
    });
    _ctrl.clear(); _scrollDown();
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() {
        _typing = false;
        _msgs.add(Message(id: 'auto', senderId: widget.match.profile.id,
          text: _autoReplies[_msgs.length % _autoReplies.length],
          timestamp: DateTime.now()));
      });
      _scrollDown();
    });
  }

  void _scrollDown() => Future.delayed(const Duration(milliseconds: 80), () {
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      screenSeed: 1,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(bottom: false, child: Column(children: [
          ClipRect(child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 12, 16, 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                border: const Border(bottom: BorderSide(color: Color(0x14FFFFFF)))),
              child: Row(children: [
                MicroTapScale(onTap: widget.onBack,
                  child: Container(width: 40, height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.white.withOpacity(0.06)),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.t2))),
                const SizedBox(width: 10),
                Container(width: 42, height: 42,
                  decoration: const BoxDecoration(shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [AppColors.cyan, AppColors.violet],
                      begin: Alignment.topLeft, end: Alignment.bottomRight)),
                  padding: const EdgeInsets.all(2),
                  child: Container(
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.surface),
                    alignment: Alignment.center,
                    child: Text(widget.match.profile.initial, style: GoogleFonts.spaceGrotesk(
                      fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.cyan)))),
                const SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.match.profile.name, style: GoogleFonts.spaceGrotesk(
                    fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.t1)),
                  Row(children: [
                    Container(width: 5, height: 5, margin: const EdgeInsets.only(right: 5),
                      decoration: BoxDecoration(color: AppColors.green, shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: AppColors.green.withOpacity(0.8), blurRadius: 5)])),
                    Text('In venue now', style: GoogleFonts.spaceGrotesk(fontSize: 11, color: AppColors.green)),
                  ]),
                ]),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.violet.withOpacity(0.15),
                    border: Border.all(color: AppColors.violet.withOpacity(0.5)),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: neonGlow(AppColors.violet, intensity: 0.3)),
                  child: Text(widget.match.profile.distance, style: GoogleFonts.spaceGrotesk(
                    fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.violet))),
              ])))),
          Expanded(child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            itemCount: _msgs.length + (_typing ? 1 : 0),
            itemBuilder: (ctx, i) {
              if (_typing && i == _msgs.length) return _buildTyping();
              return _buildBubble(_msgs[i]);
            })),
          SizedBox(height: 42, child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: _quickReplies.length,
            itemBuilder: (ctx, i) => Padding(padding: const EdgeInsets.only(right: 8),
              child: MicroTapScale(onTap: () => _send(_quickReplies[i]),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.cyan.withOpacity(0.08),
                    border: Border.all(color: AppColors.cyan.withOpacity(0.3)),
                    borderRadius: BorderRadius.circular(20)),
                  child: Text(_quickReplies[i], style: GoogleFonts.spaceGrotesk(
                    fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.cyan))))))),
          ClipRect(child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: EdgeInsets.fromLTRB(14, 10, 14, MediaQuery.of(context).padding.bottom + 100),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                border: const Border(top: BorderSide(color: Color(0x14FFFFFF)))),
              child: Row(children: [
                Expanded(child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.10))),
                  child: TextField(controller: _ctrl,
                    style: GoogleFonts.spaceGrotesk(fontSize: 14, color: AppColors.t1),
                    decoration: InputDecoration(
                      hintText: 'Transmit a message…',
                      hintStyle: GoogleFonts.spaceGrotesk(fontSize: 14, color: AppColors.t3),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)),
                    onSubmitted: _send))),
                const SizedBox(width: 10),
                MicroTapScale(onTap: () => _send(_ctrl.text),
                  child: Container(width: 46, height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [AppColors.magenta, AppColors.violet],
                        begin: Alignment.topLeft, end: Alignment.bottomRight),
                      boxShadow: neonGlow(AppColors.magenta, intensity: 0.6)),
                    child: const Icon(Icons.send_rounded, color: Colors.white, size: 20))),
              ])))),
        ]))));
  }

  Widget _buildBubble(Message m) {
    final isMe = m.senderId == 'me';
    return Padding(padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe) ...[
            Container(width: 28, height: 28,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.surface),
              alignment: Alignment.center,
              child: Text(widget.match.profile.initial, style: GoogleFonts.spaceGrotesk(
                fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.cyan))),
            const SizedBox(width: 8),
          ],
          Flexible(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
              gradient: isMe ? const LinearGradient(
                colors: [AppColors.magenta, AppColors.violet],
                begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
              color: isMe ? null : Colors.white.withOpacity(0.07),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20), topRight: const Radius.circular(20),
                bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(4),
                bottomRight: isMe ? const Radius.circular(4) : const Radius.circular(20)),
              border: isMe ? null : Border.all(color: Colors.white.withOpacity(0.08)),
              boxShadow: isMe ? neonGlow(AppColors.magenta, intensity: 0.3) : null),
            child: Text(m.text, style: GoogleFonts.spaceGrotesk(
              fontSize: 14, color: Colors.white, height: 1.4)))),
        ]));
  }

  Widget _buildTyping() => Padding(padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Container(width: 28, height: 28,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.surface),
        alignment: Alignment.center,
        child: Text(widget.match.profile.initial, style: GoogleFonts.spaceGrotesk(
          fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.cyan))),
      const SizedBox(width: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.07),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20), topRight: Radius.circular(20),
            bottomRight: Radius.circular(20), bottomLeft: Radius.circular(4)),
          border: Border.all(color: Colors.white.withOpacity(0.08))),
        child: Row(mainAxisSize: MainAxisSize.min, children: List.generate(3, (i) =>
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: Duration(milliseconds: 600 + i * 200),
            builder: (_, v, __) => Container(
              width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.cyan.withOpacity(0.3 + 0.7 * v),
                boxShadow: [BoxShadow(
                  color: AppColors.cyan.withOpacity(0.4 * v), blurRadius: 6)])))))),
    ]));
}
