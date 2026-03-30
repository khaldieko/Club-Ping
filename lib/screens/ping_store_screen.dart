import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

// ─────────────────────────────────────────────────────────────
//  PING STORE SCREEN
// ─────────────────────────────────────────────────────────────

class PingStoreScreen extends StatelessWidget {
  final int currentPings;
  const PingStoreScreen({super.key, this.currentPings = 0});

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
                  const SizedBox(width: 16),
                  Text(
                    'Ping Store',
                    style: GoogleFonts.outfit(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),

            // ── Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),

                    // Current balance card
                    SoftCard(
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: brandGradient,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.bolt_rounded,
                                color: Colors.white, size: 28),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$currentPings pings remaining',
                                style: GoogleFonts.dmSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'Free refill every 6 hours',
                                style: GoogleFonts.dmSans(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ── Club Ping Pro
                    Text(
                      'CLUB PING PRO',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ProCard(onTap: () => _mockPurchase(context, 'Club Ping Pro')),

                    const SizedBox(height: 28),
                    Text(
                      'BUY MORE PINGS',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),

                    _BundleCard(
                      count: 10,
                      price: '\$0.99',
                      label: '10 Pings',
                      color: AppColors.primary,
                      onTap: () => _mockPurchase(context, '10 pings'),
                    ),
                    const SizedBox(height: 12),
                    _BundleCard(
                      count: 50,
                      price: '\$3.99',
                      label: '50 Pings',
                      color: AppColors.accent,
                      badge: 'BEST VALUE',
                      onTap: () => _mockPurchase(context, '50 pings'),
                    ),
                    const SizedBox(height: 12),
                    _BundleCard(
                      count: 999,
                      price: '\$9.99',
                      label: 'Unlimited Night',
                      color: AppColors.secondary,
                      badge: 'TONIGHT ONLY',
                      onTap: () => _mockPurchase(context, 'unlimited night'),
                    ),

                    const SizedBox(height: 32),
                    Text(
                      'HOW PINGS WORK',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const SoftCard(
                      child: Column(
                        children: [
                          _HowRow(
                            icon: Icons.bolt_rounded,
                            color: AppColors.like,
                            text: 'Swipe right = 1 ping used',
                          ),
                          Divider(height: 20),
                          _HowRow(
                            icon: Icons.refresh_rounded,
                            color: AppColors.primary,
                            text: 'Free 3 pings every 6 hours',
                          ),
                          Divider(height: 20),
                          _HowRow(
                            icon: Icons.workspace_premium_rounded,
                            color: Color(0xFFFFB700),
                            text: 'Pro: 6 free pings every 6 hours',
                          ),
                          Divider(height: 20),
                          _HowRow(
                            icon: Icons.lock_outline_rounded,
                            color: AppColors.textMuted,
                            text: 'Store pings never expire',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _mockPurchase(BuildContext context, String item) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Purchase',
          style: GoogleFonts.dmSans(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'In a live build this would open the App Store payment flow for $item.',
          style: GoogleFonts.dmSans(
              color: AppColors.textSecondary, fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Got it',
              style: GoogleFonts.dmSans(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Club Ping Pro card ─────────────────────────────────────
class _ProCard extends StatelessWidget {
  final VoidCallback onTap;
  const _ProCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    const proGrad = LinearGradient(
      colors: [Color(0xFF1A0035), Color(0xFF2D0060)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
    const goldGrad = LinearGradient(
      colors: [Color(0xFFFFB700), Color(0xFFFF8C00)],
    );

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: proGrad,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: const Color(0xFFFFB700).withValues(alpha: 0.4), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFB700).withValues(alpha: 0.18),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              ShaderMask(
                shaderCallback: (b) => goldGrad.createShader(b),
                child: const Icon(Icons.workspace_premium_rounded,
                    color: Colors.white, size: 28),
              ),
              const SizedBox(width: 10),
              ShaderMask(
                shaderCallback: (b) => goldGrad.createShader(b),
                child: Text('Club Ping Pro',
                    style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  gradient: goldGrad,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFB700).withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text('\$15/mo',
                    style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800)),
              ),
            ]),
            const SizedBox(height: 16),
            const _ProFeature('Remove ads from the app'),
            const SizedBox(height: 8),
            const _ProFeature('6 free pings every 6 hours (vs 3)'),
            const SizedBox(height: 8),
            const _ProFeature('Incognito mode — browse unseen'),
            const SizedBox(height: 8),
            const _ProFeature('Priority placement in Discover'),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: goldGrad,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFB700).withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text('Subscribe — \$15 / month',
                  style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProFeature extends StatelessWidget {
  final String text;
  const _ProFeature(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      ShaderMask(
        shaderCallback: (b) => const LinearGradient(
                colors: [Color(0xFFFFB700), Color(0xFFFF8C00)])
            .createShader(b),
        child: const Icon(Icons.check_circle_rounded,
            color: Colors.white, size: 18),
      ),
      const SizedBox(width: 10),
      Text(text,
          style: GoogleFonts.dmSans(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
              fontWeight: FontWeight.w500)),
    ]);
  }
}

class _BundleCard extends StatelessWidget {
  final int count;
  final String price;
  final String label;
  final Color color;
  final String? badge;
  final VoidCallback onTap;

  const _BundleCard({
    required this.count,
    required this.price,
    required this.label,
    required this.color,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            ShaderMask(
              shaderCallback: (b) => LinearGradient(
                colors: [color, color.withValues(alpha: 0.7)],
              ).createShader(b),
              child: Text(
                count >= 999 ? '∞' : '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            gradient: brandGradient,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge!,
                            style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    'One-time purchase',
                    style: GoogleFonts.dmSans(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: brandGradient,
                borderRadius: BorderRadius.circular(12),
                boxShadow: glowShadow(AppColors.primary, intensity: 0.4),
              ),
              child: Text(
                price,
                style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HowRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _HowRow({required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 14),
        Text(
          text,
          style: GoogleFonts.dmSans(
            fontSize: 14,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
