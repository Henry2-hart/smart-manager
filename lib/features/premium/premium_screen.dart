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

  Widget _benefit(IconData icon, String label) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 14),
        Expanded(child: Text(label)),
      ],
    ),
  );

  Widget _planCard(String id, String titleKey) {
    final details = _billing.product(id);
    final selected =
        _premium.plan ==
        (id == PremiumConfig.monthlyProductId ? 'monthly' : 'yearly');
    return Card(
      color: selected && _premium.isPremium
          ? Theme.of(context).colorScheme.primaryContainer
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(titleKey),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    details == null
                        ? context.tr('loadingPlans')
                        : details.price,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: _buying || details == null || _premium.isChecking
                  ? null
                  : () => unawaited(_buy(id)),
              child: Text(context.tr('buyNow')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final message = _billing.message;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('goPremium'))),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge([_premium, _billing]),
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF064E3B), Color(0xFF047857)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.diamond_outlined,
                      color: Color(0xFFFDE68A),
                      size: 40,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr(
                        _premium.isPremium ? 'premiumActive' : 'goPremium',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr('premiumSubtitle'),
                      style: const TextStyle(color: Color(0xFFD1FAE5)),
                    ),
                    if (_premium.isPremium && _premium.expiresAtMillis != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Text(
                          '${context.tr('premiumValidUntil')}: ${DateFormat.yMMMd().format(DateTime.fromMillisecondsSinceEpoch(_premium.expiresAtMillis!))}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _benefit(
                Icons.description_outlined,
                context.tr('premiumBenefitReports'),
              ),
              _benefit(Icons.block_outlined, context.tr('premiumBenefitAds')),
              _benefit(
                Icons.favorite_outline,
                context.tr('premiumBenefitSupport'),
              ),
              const SizedBox(height: 20),
              if (_premium.isPremium)
                OutlinedButton.icon(
                  onPressed: () =>
                      unawaited(_billing.restore(premium: _premium)),
                  icon: const Icon(Icons.restore_outlined),
                  label: Text(context.tr('restorePurchases')),
                )
              else ...[
                if (!_isRealUser)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.tr('signInToPurchase')),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _showSignInRequired,
                          icon: const Icon(Icons.login_outlined),
                          label: Text(context.tr('signIn')),
                        ),
                      ],
                    ),
                  ),
                Text(
                  context.tr('choosePlan'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                _planCard(PremiumConfig.monthlyProductId, 'monthlyPlan'),
                _planCard(PremiumConfig.yearlyProductId, 'yearlyPlan'),
                if (_premium.isChecking)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Center(child: LinearProgressIndicator()),
                  ),
                if (message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      context.tr(message),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () =>
                      unawaited(_billing.restore(premium: _premium)),
                  icon: const Icon(Icons.restore_outlined),
                  label: Text(context.tr('restorePurchases')),
                ),
              ],
              const SizedBox(height: 20),
              Text(
                context.tr('subscriptionNote'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
