import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../painters/club_painters.dart';
import '../services/ping_service.dart';
import '../state/current_user_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

// ─────────────────────────────────────────────────────────
//  Product IDs — must match App Store Connect / Play Console
// ─────────────────────────────────────────────────────────
const _kProductIds = <String>{
  'com.clubping.pings.10',
  'com.clubping.pings.60',
  'com.clubping.unlimited.24h',
};

class PingStoreScreen extends ConsumerStatefulWidget {
  final void Function(int pings)? onPingsPurchased;

  const PingStoreScreen({
    super.key,
    this.onPingsPurchased,
  });

  @override
  ConsumerState<PingStoreScreen> createState() => _PingStoreScreenState();
}

class _PingStoreScreenState extends ConsumerState<PingStoreScreen> {
  final _iap = InAppPurchase.instance;

  bool _iapAvailable      = false;
  bool _loadingProducts   = true;
  bool _purchasing        = false;
  String? _activePurchaseId;

  final Map<String, ProductDetails> _products   = {};
  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;

  // ── Lifecycle ────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _initIap();
  }

  @override
  void dispose() {
    _purchaseSub?.cancel();
    super.dispose();
  }

  Future<void> _initIap() async {
    final available = await _iap.isAvailable();
    if (!mounted) return;
    setState(() => _iapAvailable = available);

    if (!available) {
      setState(() => _loadingProducts = false);
      return;
    }

    // Subscribe to purchase updates BEFORE making any purchase call
    _purchaseSub = _iap.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (dynamic e) {
        _showErrorSnack('Store error: ${e.toString()}');
      },
    );

    await _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _loadingProducts = true);
    try {
      final response = await _iap.queryProductDetails(_kProductIds);
      if (!mounted) return;
      if (response.error != null) {
        _showErrorSnack('Could not load prices: ${response.error!.message}');
      }
      final map = <String, ProductDetails>{};
      for (final p in response.productDetails) {
        map[p.id] = p;
      }
      setState(() {
        _products.addAll(map);
        _loadingProducts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingProducts = false);
      _showErrorSnack('Store unavailable. Check your connection.');
    }
  }

  // ── Purchase flow ────────────────────────────────────────

  Future<void> _purchase(String productId, String label, bool isUnlimited) async {
    HapticFeedback.mediumImpact();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(label: label, isUnlimited: isUnlimited),
    );
    if (confirmed != true || !mounted) return;

    // ── Debug bypass (emulator / simulator) ──────────────────────────────────
    // StoreKit returns no products in the emulator. Skip it entirely and call
    // the CF directly with a stub receipt so the balance updates in real time.
    if (kDebugMode) {
      final stubReceipt =
          'debug_${productId}_${DateTime.now().millisecondsSinceEpoch}';
      HapticFeedback.heavyImpact();
      setState(() { _purchasing = true; _activePurchaseId = productId; });
      try {
        await PingService.validatePurchase(
          productId: productId,
          receipt:   stubReceipt,
        );
        if (!mounted) return;
        setState(() { _purchasing = false; _activePurchaseId = null; });
        _showSuccessSnack(label, isUnlimited);
      } catch (e) {
        if (!mounted) return;
        setState(() { _purchasing = false; _activePurchaseId = null; });
        _showErrorSnack('Debug purchase failed: $e');
      }
      return;
    }

    // ── Production path (real StoreKit / Play Billing) ────────────────────────
    final product = _products[productId];
    if (product == null) {
      _showErrorSnack('This product is not available right now.');
      return;
    }

    HapticFeedback.heavyImpact();
    setState(() {
      _purchasing      = true;
      _activePurchaseId = productId;
    });

    try {
      // Consumables (pings_10, pings_60) are consumable; unlimited is non-consumable
      final param = PurchaseParam(productDetails: product);
      if (isUnlimited) {
        await _iap.buyNonConsumable(purchaseParam: param);
      } else {
        await _iap.buyConsumable(purchaseParam: param);
      }
      // Actual result handled in _handlePurchaseUpdates stream callback
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() { _purchasing = false; _activePurchaseId = null; });
      _showErrorSnack(e.message ?? 'Purchase failed. Please try again.');
    } catch (e) {
      if (!mounted) return;
      setState(() { _purchasing = false; _activePurchaseId = null; });
      _showErrorSnack('Purchase failed. Please try again.');
    }
  }

  // ── Purchase stream handler ──────────────────────────────

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _verifyAndCredit(purchase);
          break;
        case PurchaseStatus.error:
          if (mounted) {
            setState(() { _purchasing = false; _activePurchaseId = null; });
            _showErrorSnack(
                purchase.error?.message ?? 'Purchase failed. Please try again.');
          }
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          break;
        case PurchaseStatus.canceled:
          if (mounted) {
            setState(() { _purchasing = false; _activePurchaseId = null; });
          }
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          break;
        case PurchaseStatus.pending:
          // Still processing — keep spinner visible
          break;
      }
    }
  }

  Future<void> _verifyAndCredit(PurchaseDetails purchase) async {
    final productId = purchase.productID;
    final receipt   = purchase.verificationData.serverVerificationData;
    final isUnlimited = productId == 'com.clubping.unlimited.24h';
    final label = _products[productId]?.title ?? productId;

    try {
      final result = await PingService.validatePurchase(
        productId: productId,
        receipt:   receipt,
      );

      // Acknowledge / finish the purchase on the platform side
      if (purchase.pendingCompletePurchase) {
        await _iap.completePurchase(purchase);
      }

      if (!mounted) return;
      setState(() { _purchasing = false; _activePurchaseId = null; });
      _showSuccessSnack(label, isUnlimited);
      if (!isUnlimited) widget.onPingsPurchased?.call(result.pings);
    } catch (e) {
      // Server rejected the receipt — still finish the platform transaction
      // to avoid the OS repeatedly re-delivering it, but do NOT credit.
      if (purchase.pendingCompletePurchase) {
        await _iap.completePurchase(purchase);
      }
      if (!mounted) return;
      setState(() { _purchasing = false; _activePurchaseId = null; });
      _showErrorSnack('Verification failed. Please contact support.');
    }
  }

  // ── Snack helpers ────────────────────────────────────────

  void _showSuccessSnack(String label, bool isUnlimited) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.bolt_rounded, color: AppColors.cyan, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(
          isUnlimited ? 'Unlimited pings active for 24h!' : '$label added!',
          style: GoogleFonts.nunito(
              color: Colors.white, fontWeight: FontWeight.w600),
        )),
      ]),
      backgroundColor: const Color(0xFF1A0035),
      duration: const Duration(seconds: 3),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ));
  }

  void _showErrorSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message,
          style: GoogleFonts.nunito(color: Colors.white)),
      backgroundColor: AppColors.nope,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ));
  }

  // ── Price helper ─────────────────────────────────────────
  /// Returns the localized price from the store, or a fallback string.
  String _price(String productId, String fallback) {
    return _products[productId]?.price ?? fallback;
  }

  // ── Build ────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final balance         = ref.watch(pingBalanceProvider);
    final unlimitedUntil  = ref.watch(unlimitedUntilProvider);
    final unlimitedActive = ref.watch(hasUnlimitedProvider);

    return AnimatedClubBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(child: Column(children: [
          // ── Header ───────────────────────────────────────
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
                  style: GoogleFonts.nunito(
                      fontSize: 20, fontWeight: FontWeight.w800,
                      color: Colors.white)),
              )),
              const SizedBox(width: 44),
            ]),
          ),

          // ── Unavailable banner ───────────────────────────
          if (!_iapAvailable && !_loadingProducts)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.nope.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.nope.withValues(alpha: 0.4)),
                ),
                child: Row(children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: AppColors.nope, size: 18),
                  const SizedBox(width: 10),
                  Expanded(child: Text(
                    'Purchases are unavailable on this device.',
                    style: GoogleFonts.nunito(
                        fontSize: 13, color: AppColors.t2),
                  )),
                ]),
              ),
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
                        unlimitedActive ? '∞  Unlimited active' : '$balance pings',
                        style: GoogleFonts.nunito(
                            fontSize: 22, fontWeight: FontWeight.w800,
                            color: AppColors.t1)),
                      Text(
                        unlimitedActive
                            ? 'Expires ${_fmtExpiry(unlimitedUntil!)}'
                            : 'Your current balance',
                        style: GoogleFonts.nunito(
                            fontSize: 12, color: AppColors.t3)),
                    ],
                  )),
                ]),
              ),
              const SizedBox(height: 28),

              // ── Section label ─────────────────────────────
              Align(alignment: Alignment.centerLeft,
                child: Text('BUY PINGS',
                  style: GoogleFonts.nunito(
                      fontSize: 11, fontWeight: FontWeight.w700,
                      color: AppColors.t3, letterSpacing: 1.5))),
              const SizedBox(height: 12),

              // ── 10 pings ──────────────────────────────────
              _StoreCard(
                icon:        Icons.bolt_rounded,
                title:       '10 Pings',
                subtitle:    'A handful to keep the night going',
                price:       _price('com.clubping.pings.10', '\$2'),
                accentColor: AppColors.cyan,
                loading:     _activePurchaseId == 'com.clubping.pings.10',
                disabled:    _purchasing ||
                             (!kDebugMode && (_loadingProducts || !_iapAvailable)),
                onTap:       (_purchasing ||
                             (!kDebugMode && (_loadingProducts || !_iapAvailable)))
                    ? null
                    : () => _purchase('com.clubping.pings.10', '10 pings', false),
              ),
              const SizedBox(height: 12),

              // ── 60 pings ──────────────────────────────────
              _StoreCard(
                icon:        Icons.bolt_rounded,
                title:       '60 Pings',
                subtitle:    'Best value — ping all night',
                price:       _price('com.clubping.pings.60', '\$10'),
                accentColor: AppColors.magenta,
                badge:       'BEST VALUE',
                loading:     _activePurchaseId == 'com.clubping.pings.60',
                disabled:    _purchasing ||
                             (!kDebugMode && (_loadingProducts || !_iapAvailable)),
                onTap:       (_purchasing ||
                             (!kDebugMode && (_loadingProducts || !_iapAvailable)))
                    ? null
                    : () => _purchase('com.clubping.pings.60', '60 pings', false),
              ),
              const SizedBox(height: 12),

              // ── Unlimited 24h ─────────────────────────────
              _StoreCard(
                icon:        Icons.all_inclusive_rounded,
                title:       'Unlimited 24h',
                subtitle:    'Ping without limits — tonight and beyond',
                price:       _price('com.clubping.unlimited.24h', '\$15'),
                accentColor: AppColors.violet,
                badge:       'TONIGHT SPECIAL',
                isUnlimited: true,
                loading:     _activePurchaseId == 'com.clubping.unlimited.24h',
                disabled:    unlimitedActive || _purchasing ||
                             (!kDebugMode && (_loadingProducts || !_iapAvailable)),
                onTap:       (unlimitedActive || _purchasing ||
                             (!kDebugMode && (_loadingProducts || !_iapAvailable)))
                    ? null
                    : () => _purchase(
                          'com.clubping.unlimited.24h', 'Unlimited 24h', true),
              ),
              const SizedBox(height: 28),

              // ── Restore purchases link (iOS only) ─────────
              if (Platform.isIOS)
                GestureDetector(
                  onTap: () => _iap.restorePurchases(),
                  child: Text('Restore purchases',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: AppColors.cyan,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.cyan,
                    )),
                ),
              if (Platform.isIOS) const SizedBox(height: 20),

              // ── How pings work ────────────────────────────
              Align(alignment: Alignment.centerLeft,
                child: Text('HOW PINGS WORK',
                  style: GoogleFonts.nunito(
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
      style: GoogleFonts.nunito(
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
  final bool isUnlimited, disabled, loading;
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
    this.disabled     = false,
    this.loading      = false,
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
                border: Border.all(color: accentColor.withValues(alpha: 0.4))),
              child: Icon(icon, color: accentColor, size: 24)),
            const SizedBox(width: 14),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(child: Text(title,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                          fontSize: 15, fontWeight: FontWeight.w700,
                          color: AppColors.t1))),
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
                        style: GoogleFonts.nunito(
                            fontSize: 9, fontWeight: FontWeight.w800,
                            color: accentColor, letterSpacing: 0.5))),
                  ],
                ]),
                const SizedBox(height: 2),
                Text(subtitle, style: GoogleFonts.nunito(
                    fontSize: 12, color: AppColors.t3)),
              ],
            )),
            Container(
              width: 64, height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [accentColor,
                      Color.lerp(accentColor, AppColors.violet, 0.4)!]),
                borderRadius: BorderRadius.circular(12),
                boxShadow: neonGlow(accentColor, intensity: 0.4)),
              child: Center(
                child: loading
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text(price, style: GoogleFonts.nunito(
                        fontSize: 14, fontWeight: FontWeight.w800,
                        color: Colors.white)),
              )),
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
            style: GoogleFonts.nunito(
                fontSize: 18, fontWeight: FontWeight.w800,
                color: AppColors.t1)),
          const SizedBox(height: 8),
          Text(
            isUnlimited
                ? 'Activate Unlimited Pings for 24 hours?'
                : 'Add $label to your balance?',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
                fontSize: 14, color: AppColors.t2, height: 1.4)),
          const SizedBox(height: 8),
          Text('This will charge your payment method on file.',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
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
