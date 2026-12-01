import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/premium/billing_service.dart';
import '../../core/premium/premium_config.dart';
import '../../core/premium/premium_service.dart';
import '../auth/auth_screen.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  late PremiumService _premium;
  final BillingService _billing = BillingService.instance;
  bool _attached = false;
  bool _wasPremium = false;
  bool _buying = false;
  String _selectedProductId = PremiumConfig.monthlyProductId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_attached) return;
    _attached = true;
    _premium = PremiumScope.of(context);
    _premium.addListener(_onPremiumChanged);
    _billing.addListener(_onBillingChanged);
    _wasPremium = _premium.isPremium;
    unawaited(_billing.initialize(premium: _premium));
  }

  void _onPremiumChanged() {
    if (!mounted) return;
    if (_premium.isPremium && !_wasPremium) {
      _wasPremium = true;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('premiumActive'))));
      return;
    }
    if (!_premium.isPremium) _wasPremium = false;
    setState(() {});
  }

  void _onBillingChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _premium.removeListener(_onPremiumChanged);
    _billing.removeListener(_onBillingChanged);
    super.dispose();
  }

  bool get _isRealUser {
    if (Firebase.apps.isEmpty) return false;
    final user = FirebaseAuth.instance.currentUser;
    return user != null && !user.isAnonymous;
  }

  Future<void> _buy(String productId) async {
    setState(() => _buying = true);
    try {
      await _billing.buy(productId, premium: _premium);
    } on PremiumSignInRequiredException {
      if (mounted) _showSignInRequired();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('purchaseFailed'))));
      }
    } finally {
      if (mounted) setState(() => _buying = false);
    }
  }

  void _showSignInRequired() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('signIn')),
        content: Text(context.tr('signInToPurchase')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.tr('maybeLater')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const AuthGate()),
                (_) => false,
              );
            },
            child: Text(context.tr('signIn')),
          ),
        ],
      ),
    );
  }

  Widget _benefit(IconData icon, String label) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: colors.primary, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Icon(Icons.check_circle_rounded, color: colors.primary, size: 20),
        ],
      ),
    );
  }

  Widget _planCard(String id, String titleKey) {
    final details = _billing.product(id);
    final selected = _selectedProductId == id;
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? colors.primaryContainer.withValues(alpha: 0.55)
          : colors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => setState(() => _selectedProductId = id),
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? colors.primary : colors.outline,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(titleKey),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      details == null
                          ? context.tr(
                              _billing.message == 'billingUnavailable'
                                  ? 'billingUnavailable'
                                  : _billing.notFoundIds.contains(id)
                                  ? 'productsNotFound'
                                  : 'loadingPlans',
                            )
                          : details.price,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('goPremium'))),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge([_premium, _billing]),
          builder: (context, _) {
            final message = _billing.message;
            final colors = Theme.of(context).colorScheme;
            final selectedProduct = _billing.product(_selectedProductId);
            final canPurchase =
                !_premium.isPremium &&
                selectedProduct != null &&
                !_buying &&
                !_billing.busy &&
                !_premium.isChecking;
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF073B2D), Color(0xFF0B6148)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF073B2D)
                                  .withValues(alpha: 0.18),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              right: -26,
                              bottom: -34,
                              child: Icon(
                                Icons.diamond_outlined,
                                size: 144,
                                color: Colors.white.withValues(alpha: 0.06),
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(30),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.12,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.diamond_outlined,
                                        color: Color(0xFFF1D58A),
                                        size: 16,
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        context.tr('premium'),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  context.tr(
                                    _premium.isPremium
                                        ? 'premiumActive'
                                        : 'goPremium',
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 27,
                                    height: 1.12,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  context.tr('premiumSubtitle'),
                                  style: const TextStyle(
                                    color: Color(0xFFD3E8DF),
                                    height: 1.45,
                                    fontSize: 15,
                                  ),
                                ),
                                if (_premium.isPremium &&
                                    _premium.expiresAtMillis != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 16),
                                    child: Text(
                                      '${context.tr('premiumValidUntil')}: ${DateFormat.yMMMd().format(DateTime.fromMillisecondsSinceEpoch(_premium.expiresAtMillis!))}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      _benefit(
                        Icons.description_outlined,
                        context.tr('premiumBenefitReports'),
                      ),
                      _benefit(
                        Icons.block_outlined,
                        context.tr('premiumBenefitAds'),
                      ),
                      _benefit(
                        Icons.favorite_outline,
                        context.tr('premiumBenefitSupport'),
                      ),
                      if (!_premium.isPremium) ...[
                        const SizedBox(height: 20),
                        Text(
                          context.tr('choosePlan'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        _planCard(
                          PremiumConfig.monthlyProductId,
                          'monthlyPlan',
                        ),
                        const SizedBox(height: 10),
                        _planCard(PremiumConfig.yearlyProductId, 'yearlyPlan'),
                      ],
                      if (_premium.isChecking || _billing.busy)
                        const Padding(
                          padding: EdgeInsets.only(top: 16),
                          child: LinearProgressIndicator(),
                        ),
                      if (message != null)
                        Container(
                          margin: const EdgeInsets.only(top: 14),
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: message == 'purchaseCancelled'
                                ? colors.surfaceContainerHighest
                                : colors.errorContainer,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                message == 'purchaseCancelled'
                                    ? Icons.info_outline_rounded
                                    : Icons.error_outline_rounded,
                                color: message == 'purchaseCancelled'
                                    ? colors.onSurfaceVariant
                                    : colors.onErrorContainer,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  context.tr(message),
                                  style: TextStyle(
                                    color: message == 'purchaseCancelled'
                                        ? colors.onSurfaceVariant
                                        : colors.onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (!_premium.isPremium && !_isRealUser)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: TextButton.icon(
                            onPressed: _showSignInRequired,
                            icon: const Icon(Icons.lock_outline_rounded),
                            label: Text(context.tr('signInToPurchase')),
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(
                      top: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_premium.isPremium)
                          OutlinedButton.icon(
                            onPressed: _billing.busy
                                ? null
                                : () => unawaited(
                                    _billing.restore(premium: _premium),
                                  ),
                            icon: const Icon(Icons.restore_outlined),
                            label: Text(context.tr('restorePurchases')),
                          )
                        else ...[
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: FilledButton(
                              onPressed: canPurchase
                                  ? () => unawaited(_buy(_selectedProductId))
                                  : null,
                              child: _buying || _billing.busy
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(context.tr('buyNow')),
                            ),
                          ),
                          TextButton(
                            onPressed: _billing.busy
                                ? null
                                : () => unawaited(
                                    _billing.restore(premium: _premium),
                                  ),
                            child: Text(context.tr('restorePurchases')),
                          ),
                          Text(
                            context.tr('subscriptionNote'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
