import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class PingStoreScreen extends StatefulWidget {
  final int currentPings;
  final void Function(int pings)? onPingsPurchased;

  const PingStoreScreen({
    super.key,
    this.currentPings = 0,
    this.onPingsPurchased,
  });

  @override
  State<PingStoreScreen> createState() => _PingStoreScreenState();
}

class _PingStoreScreenState extends State<PingStoreScreen> {
  late int _balance;
  // null = no unlimited active, otherwise expiry time
  DateTime? _unlimitedUntil;
  bool _unlimitedActive = false;
  Timer? _unlimitedTimer;

  @override
  void initState() {
    super.initState();
    _balance = widget.currentPings;
  }

  @override
  void dispose() {
    _unlimitedTimer?.cancel();
    super.dispose();
  }

  void _purchase(int pings, String label, bool isUnlimited) {
    HapticFeedback.mediumImpact();
    showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(label: label, isUnlimited: isUnlimited),
    ).then((confirmed) {
      if (confirmed != true || !mounted) return;
      HapticFeedback.heavyImpact();
      setState(() {
        if (isUnlimited) {
          _unlimitedActive = true;
          _unlimitedUntil  = DateTime.now().add(const Duration(hours: 24));
          _unlimitedTimer?.cancel();
          _unlimitedTimer = Timer(const Duration(hours: 24), () {
            if (mounted) setState(() => _unlimitedActive = false);
          });
        } else {
          _balance += pings;
          widget.onPingsPurchased?.call(pings);
        }
      });
      _showSuccessSnack(label, isUnlimited);
    });
  }

  void _showSuccessSnack(String label, bool isUnlimited) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.bolt_rounded, color: AppColors.cyan, size: 18),
        const SizedBox(width: 8),
        Text(isUnlimited ? '⚡ Unlimited pings active for 24h!'
            : '⚡ $label added to your balance!',
          style: GoogleFonts.spaceGrotesk(
              color: Colors.white, fontWeight: FontWeight.w600)),
      ]),
      backgroundColor: const Color(0xFF1A0035),
      duration: const Duration(seconds: 3),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(child: Column(children: [
          // ── Header ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 20, 0),
            child: Row(children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: AppColors.t2, size: 20)),
              Expanded(child: ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (b) => const LinearGradient(
                  colors: [AppColors.cyan, AppColors.magenta],
                ).createShader(b),
                child: Text('Ping Store',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 20, fontWeight: FontWeight.w800,
                      color: Colors.white)),
              )),
              const SizedBox(width: 44),
            ]),
          ),

          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: Column(children: [

              // ── Balance card ──────────────────────────────
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    AppColors.cyan.withValues(alpha: 0.1),
                    AppColors.magenta.withValues(alpha: 0.07),
                  ], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: AppColors.cyan.withValues(alpha: 0.3))),
                child: Row(children: [
                  Container(
                    width: 56, height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                          colors: [AppColors.cyan, AppColors.magenta]),
                      boxShadow: neonGlow(AppColors.cyan, intensity: 0.5)),
                    child: const Icon(Icons.bolt_rounded,
                        color: Colors.white, size: 30)),
                  const SizedBox(width: 16),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _unlimitedActive ? '∞  Unlimited active' : '$_balance pings',
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: 22, fontWeight: FontWeight.w800,
                            color: AppColors.t1)),
                      Text(
                        _unlimitedActive
                            ? 'Expires ${_fmtExpiry(_unlimitedUntil!)}'
                            : 'Your current balance',
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: 12, color: AppColors.t3)),
                    ],
                  )),
                ]),
              ),
              const SizedBox(height: 28),

              // ── Section label ─────────────────────────────
              Align(alignment: Alignment.centerLeft,
                child: Text('BUY PINGS',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 11, fontWeight: FontWeight.w700,
                      color: AppColors.t3, letterSpacing: 1.5))),
              const SizedBox(height: 12),

              // ── $1 — 10 pings ─────────────────────────────
              _StoreCard(
                icon: Icons.bolt_rounded,
                title: '10 Pings',
                subtitle: 'A handful to keep the night going',
                price: '\$1',
                accentColor: AppColors.cyan,
                onTap: () => _purchase(10, '10 pings', false),
              ),
              const SizedBox(height: 12),

              // ── $5 — 60 pings ─────────────────────────────
              _StoreCard(
                icon: Icons.bolt_rounded,
                title: '60 Pings',
                subtitle: 'Best value — ping all night',
                price: '\$5',
                accentColor: AppColors.magenta,
                badge: 'BEST VALUE',
                onTap: () => _purchase(60, '60 pings', false),
              ),
              const SizedBox(height: 12),

              // ── $10 — unlimited 24h ───────────────────────
              _StoreCard(
                icon: Icons.all_inclusive_rounded,
                title: 'Unlimited 24h',
                subtitle: 'Ping without limits — tonight and beyond',
                price: '\$10',
                accentColor: AppColors.violet,
                badge: 'TONIGHT SPECIAL',
                isUnlimited: true,
                disabled: _unlimitedActive,
                onTap: _unlimitedActive
                    ? null
                    : () => _purchase(0, 'Unlimited 24h', true),
              ),
              const SizedBox(height: 28),

              // ── How pings work ────────────────────────────
              Align(alignment: Alignment.centerLeft,
                child: Text('HOW PINGS WORK',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 11, fontWeight: FontWeight.w700,
                      color: AppColors.t3, letterSpacing: 1.5))),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08))),
                child: Column(children: [
                  _howRow(Icons.swipe_right_rounded, AppColors.magenta,
                      'Swipe right to ping someone — costs 1 ping'),
                  const Divider(height: 20, color: Color(0x12FFFFFF)),
                  _howRow(Icons.bolt_rounded, AppColors.cyan,
                      'Everyone starts with 10 free pings'),
                  const Divider(height: 20, color: Color(0x12FFFFFF)),
                  _howRow(Icons.refresh_rounded, AppColors.cyan,
                      'Balance tops up to 10 every 6 hours (purchased pings are never reset)'),
                  const Divider(height: 20, color: Color(0x12FFFFFF)),
                  _howRow(Icons.people_rounded, AppColors.violet,
                      'Sign up with a referral code and get 15 pings to start'),
                  const Divider(height: 20, color: Color(0x12FFFFFF)),
                  _howRow(Icons.all_inclusive_rounded, AppColors.gold,
                      'Unlimited 24h lets you ping freely for a full day'),
                ]),
              ),
            ]),
          )),
        ])),
      ),
    );
  }

  Widget _howRow(IconData icon, Color color, String text) => Row(children: [
    Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, color: color, size: 18)),
    const SizedBox(width: 12),
    Expanded(child: Text(text,
      style: GoogleFonts.spaceGrotesk(
          fontSize: 13, color: AppColors.t2, height: 1.4))),
  ]);

  String _fmtExpiry(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

// ── Store card ─────────────────────────────────────────────
class _StoreCard extends StatelessWidget {
  final IconData icon;
  final String title, subtitle, price;
  final Color accentColor;
  final String? badge;
  final bool isUnlimited, disabled;
  final VoidCallback? onTap;

  const _StoreCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.accentColor,
    required this.onTap,
    this.badge,
    this.isUnlimited = false,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: disabled ? 0.5 : 1.0,
      child: MicroTapScale(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              accentColor.withValues(alpha: 0.08),
              Colors.transparent,
            ], begin: Alignment.centerLeft, end: Alignment.centerRight),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accentColor.withValues(alpha: 0.35))),
          child: Row(children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accentColor.withValues(alpha: 0.15),
                border: Border.all(
                    color: accentColor.withValues(alpha: 0.4))),
              child: Icon(icon, color: accentColor, size: 24)),
            const SizedBox(width: 14),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(title, style: GoogleFonts.spaceGrotesk(
                      fontSize: 15, fontWeight: FontWeight.w700,
                      color: AppColors.t1)),
                  if (badge != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: accentColor.withValues(alpha: 0.5))),
                      child: Text(badge!,
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: 9, fontWeight: FontWeight.w800,
                            color: accentColor, letterSpacing: 0.5))),
                  ],
                ]),
                const SizedBox(height: 2),
                Text(subtitle, style: GoogleFonts.spaceGrotesk(
                    fontSize: 12, color: AppColors.t3)),
              ],
            )),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [accentColor,
                      Color.lerp(accentColor, AppColors.violet, 0.4)!]),
                borderRadius: BorderRadius.circular(12),
                boxShadow: neonGlow(accentColor, intensity: 0.4)),
              child: Text(price, style: GoogleFonts.spaceGrotesk(
                  fontSize: 15, fontWeight: FontWeight.w800,
                  color: Colors.white))),
          ]),
        ),
      ),
    );
  }
}

// ── Confirm dialog ─────────────────────────────────────────
class _ConfirmDialog extends StatelessWidget {
  final String label;
  final bool isUnlimited;
  const _ConfirmDialog({required this.label, required this.isUnlimited});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF0D001A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
                color: AppColors.cyan.withValues(alpha: 0.2))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                  colors: [AppColors.cyan, AppColors.magenta]),
              boxShadow: neonGlow(AppColors.cyan, intensity: 0.4)),
            child: Icon(
              isUnlimited ? Icons.all_inclusive_rounded : Icons.bolt_rounded,
              color: Colors.white, size: 28)),
          const SizedBox(height: 16),
          Text('Confirm purchase',
            style: GoogleFonts.spaceGrotesk(
                fontSize: 18, fontWeight: FontWeight.w800,
                color: AppColors.t1)),
          const SizedBox(height: 8),
          Text(
            isUnlimited
                ? 'Activate Unlimited Pings for 24 hours?'
                : 'Add $label to your balance?',
            textAlign: TextAlign.center,
            style: GoogleFonts.spaceGrotesk(
                fontSize: 14, color: AppColors.t2, height: 1.4)),
          const SizedBox(height: 8),
          Text('This would charge your payment method.',
            textAlign: TextAlign.center,
            style: GoogleFonts.spaceGrotesk(
                fontSize: 12, color: AppColors.t3)),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: GhostButton(
              label: 'Cancel',
              onPressed: () => Navigator.pop(context, false))),
            const SizedBox(width: 12),
            Expanded(child: GradientButton(
              label: 'Buy now',
              height: 48,
              onPressed: () => Navigator.pop(context, true))),
          ]),
        ]),
      ),
    );
  }
}
