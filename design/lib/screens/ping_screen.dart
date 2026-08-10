import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class PingScreen extends StatefulWidget {
  const PingScreen({super.key});
  @override
  State<PingScreen> createState() => _PingScreenState();
}

class _PingScreenState extends State<PingScreen> {
  Match? _open;

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      showFullScene: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, anim) => SlideTransition(
              position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
                  .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
              child: child),
            child: _open == null
              ? _MatchList(key: const ValueKey('list'), matches: kMockMatches,
                  onOpen: (m) => setState(() => _open = m))
              : _ChatView(key: ValueKey(_open!.id), match: _open!,
                  onBack: () => setState(() => _open = null),
                  onSend: (text) => setState(() {
                    _open!.messages.add(Message(
                      id: DateTime.now().toString(), senderId: 'me',
                      text: text, timestamp: DateTime.now(), isRead: true));
                    Future.delayed(const Duration(milliseconds: 1300), () {
                      if (mounted) {
                        setState(() {
                        final rs = ['Near the purple lights! 💜', 'Bar in 5? 🍸',
                          'The rooftop is incredible rn 🌙', "Let's go!! 🔥", 'This DJ is insane'];
                        _open!.messages.add(Message(
                          id: DateTime.now().toIso8601String(),
                          senderId: _open!.profile.id,
                          text: rs[DateTime.now().millisecond % rs.length],
                          timestamp: DateTime.now()));
                      });
                      }
                    });
                  }),
              ),
          ),
        ),
      ),
    );
  }
}

// ── Match list ─────────────────────────────────────────────
class _MatchList extends StatelessWidget {
  final List<Match> matches;
  final ValueChanged<Match> onOpen;
  const _MatchList({super.key, required this.matches, required this.onOpen});

  @override
  Widget build(BuildContext context) => CustomScrollView(slivers: [
    SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(22, 18, 22, 0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Pings', style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.t1)),
      Text('${matches.length} mutual matches tonight',
        style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.t2, height: 1.5)),
    ]))),

    SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Padding(padding: EdgeInsets.fromLTRB(22, 22, 22, 12),
        child: SectionHeader(title: 'NEW MATCHES')),
      SizedBox(height: 100, child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        itemCount: matches.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (_, i) => _Bubble(match: matches[i], onTap: () => onOpen(matches[i])),
      )),
    ])),

    const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(22, 14, 22, 0), child: NeonDivider())),

    const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(22, 14, 22, 8),
      child: SectionHeader(title: 'MESSAGES'))),

    SliverList(delegate: SliverChildBuilderDelegate(
      (_, i) => CardEntranceAnimation(
        index: i,
        child: _ThreadRow(match: matches[i], onTap: () => onOpen(matches[i])),
      ),
      childCount: matches.length,
    )),
    const SliverToBoxAdapter(child: SizedBox(height: 100)),
  ]);
}

// ── Match bubble ───────────────────────────────────────────
class _Bubble extends StatelessWidget {
  final Match match;
  final VoidCallback onTap;
  const _Bubble({required this.match, required this.onTap});

  @override
  Widget build(BuildContext context) => MicroTapScale(
    onTap: onTap,
    child: Column(children: [
      Stack(children: [
        Container(width: 64, height: 64, padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: brandGradient,
            boxShadow: neonGlow(AppColors.primary, intensity: 0.45)),
          child: ClipOval(child: Image.network(match.profile.photoUrl, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: AppColors.card,
              alignment: Alignment.center, child: Text(match.profile.initial,
                style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.primary)))))),
        Positioned(right: 2, bottom: 2, child: Container(width: 13, height: 13,
          decoration: BoxDecoration(color: AppColors.like, shape: BoxShape.circle,
            border: Border.all(color: AppColors.bg, width: 2.5),
            boxShadow: neonGlow(AppColors.like, intensity: 0.7)))),
      ]),
      const SizedBox(height: 5),
      Text(match.profile.name, style: GoogleFonts.outfit(
        fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.t2)),
    ]),
  );
}

// ── Thread row ─────────────────────────────────────────────
class _ThreadRow extends StatelessWidget {
  final Match match;
  final VoidCallback onTap;
  const _ThreadRow({required this.match, required this.onTap});

  String _fmt(DateTime dt) {
    final d = DateTime.now().difference(dt);
    if (d.inMinutes < 1) return 'now';
    if (d.inMinutes < 60) return '${d.inMinutes}m';
    return '${d.inHours}h';
  }

  @override
  Widget build(BuildContext context) {
    final last = match.lastMessage;
    final hasUnread = match.unreadCount > 0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.card.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: hasUnread ? AppColors.border2 : AppColors.border),
          boxShadow: cardShadow,
        ),
        child: Row(children: [
          ProfileAvatar(initial: match.profile.initial, size: 50, glow: hasUnread),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(match.profile.name, style: GoogleFonts.outfit(
                fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.t1)),
              const Spacer(),
              if (last != null) Text(_fmt(last.timestamp), style: GoogleFonts.dmSans(
                fontSize: 12, color: hasUnread ? AppColors.primary : AppColors.t3,
                fontWeight: hasUnread ? FontWeight.w600 : FontWeight.w400)),
            ]),
            const SizedBox(height: 3),
            Text(last != null ? (last.senderId == 'me' ? 'You: ${last.text}' : last.text) : 'Say hello! 👋',
              style: GoogleFonts.dmSans(fontSize: 13,
                color: hasUnread ? AppColors.t1 : AppColors.t2,
                fontWeight: hasUnread ? FontWeight.w500 : FontWeight.w400),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          ])),
          const SizedBox(width: 8),
          if (hasUnread) Container(width: 20, height: 20,
            decoration: const BoxDecoration(gradient: brandGradient, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text('${match.unreadCount}', style: GoogleFonts.outfit(
              fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
          if (!hasUnread) const Icon(Icons.chevron_right_rounded, color: AppColors.t3, size: 20),
        ]),
      ),
    );
  }
}

// ── Chat view ──────────────────────────────────────────────
class _ChatView extends StatefulWidget {
  final Match match;
  final VoidCallback onBack;
  final ValueChanged<String> onSend;
  const _ChatView({super.key, required this.match, required this.onBack, required this.onSend});
  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final _inp = TextEditingController();
  final _scroll = ScrollController();
  static const _qr = ['Hey! 👋', 'Where are you?', 'Meet at the bar? 🍸', 'This set is fire 🔥', 'Rooftop later? 🌙'];

  @override
  void dispose() { _inp.dispose(); _scroll.dispose(); super.dispose(); }

  void _send() {
    final t = _inp.text.trim(); if (t.isEmpty) return;
    _inp.clear(); widget.onSend(t);
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 100,
        duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.match.profile;
    return Column(children: [
      // Header
      Container(padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.card.withValues(alpha: 0.9),
          border: const Border(bottom: BorderSide(color: AppColors.border))),
        child: Row(children: [
          GestureDetector(onTap: widget.onBack, child: Container(
            width: 38, height: 38, decoration: BoxDecoration(
              color: AppColors.cardHigh, borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border)),
            child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.t2))),
          const SizedBox(width: 12),
          Container(width: 44, height: 44, padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: brandGradient),
            child: ClipOval(child: Image.network(p.photoUrl, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: AppColors.card,
                alignment: Alignment.center, child: Text(p.initial,
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primary)))))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name, style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.t1)),
            Row(children: [
              Container(width: 6, height: 6, margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(color: AppColors.like, shape: BoxShape.circle,
                  boxShadow: neonGlow(AppColors.like, intensity: 0.7))),
              Text('At ${p.location}', style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.t2)),
            ]),
          ])),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border2)),
            child: Text(p.distance, style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary))),
        ])),

      // Messages
      Expanded(child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
        itemCount: widget.match.messages.length,
        itemBuilder: (_, i) {
          final m = widget.match.messages[i];
          final me = m.senderId == 'me';
          return Padding(
            padding: EdgeInsets.only(bottom: 9, left: me ? 56 : 0, right: me ? 0 : 56),
            child: Align(
              alignment: me ? Alignment.centerRight : Alignment.centerLeft,
              child: Column(crossAxisAlignment: me ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  decoration: BoxDecoration(
                    gradient: me ? brandGradient : null,
                    color: me ? null : AppColors.card,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18), topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(me ? 18 : 4),
                      bottomRight: Radius.circular(me ? 4 : 18)),
                    border: me ? null : Border.all(color: AppColors.border),
                    boxShadow: me ? neonGlow(AppColors.primary, intensity: 0.28) : cardShadow,
                  ),
                  child: Text(m.text, style: GoogleFonts.dmSans(
                    fontSize: 15, color: me ? Colors.white : AppColors.t1, height: 1.42))),
                const SizedBox(height: 3),
                Text('${m.timestamp.hour.toString().padLeft(2,'0')}:${m.timestamp.minute.toString().padLeft(2,'0')}',
                  style: GoogleFonts.dmSans(fontSize: 11, color: AppColors.t3)),
              ]),
            ),
          );
        },
      )),

      // Quick replies
      SizedBox(height: 44, child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: _qr.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => GestureDetector(
          onTap: () { _inp.text = _qr[i]; _send(); },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border2)),
            child: Text(_qr[i], style: GoogleFonts.outfit(
              fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.primary)))),
      )),
      const SizedBox(height: 8),

      // Input bar
      Container(padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        decoration: BoxDecoration(
          color: AppColors.card.withValues(alpha: 0.9),
          border: const Border(top: BorderSide(color: AppColors.border))),
        child: Row(children: [
          Expanded(child: Container(
            decoration: BoxDecoration(color: AppColors.cardHigh,
              borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.border2)),
            child: TextField(controller: _inp, style: GoogleFonts.dmSans(fontSize: 15, color: AppColors.t1),
              decoration: InputDecoration(
                hintText: 'Say something…', hintStyle: GoogleFonts.dmSans(color: AppColors.t3),
                border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
              onSubmitted: (_) => _send(), textInputAction: TextInputAction.send))),
          const SizedBox(width: 9),
          GestureDetector(onTap: _send, child: Container(
            width: 46, height: 46,
            decoration: BoxDecoration(gradient: brandGradient, shape: BoxShape.circle,
              boxShadow: neonGlow(AppColors.primary, intensity: 0.5)),
            child: const Icon(Icons.send_rounded, color: Colors.white, size: 20))),
        ])),
    ]);
  }
}
