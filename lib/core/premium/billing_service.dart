import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'premium_config.dart';
import 'premium_service.dart';

/// Thrown when a guest or signed-out user tries to buy premium.
class PremiumSignInRequiredException implements Exception {
  const PremiumSignInRequiredException();
}

/// Wraps Google Play billing and delegates token verification to the Firebase
/// Cloud Function, which is the only writer of the Firestore entitlement.
class BillingService extends ChangeNotifier {
  BillingService._();

  static final BillingService instance = BillingService._();

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  final Map<String, ProductDetails> _products = <String, ProductDetails>{};

  bool _started = false;
  bool _available = false;
  bool _busy = false;
  String? _message;

  bool get available => _available;
  bool get busy => _busy;
  bool get productsLoaded => _products.isNotEmpty;
  Set<String> get notFoundIds => _notFoundIds;
  String? get message => _message;
  ProductDetails? product(String id) => _products[id];

  final Set<String> _notFoundIds = <String>{};

  /// Subscribe to the purchase stream as early as possible so that purchases
  /// completed outside the app (or in a previous session) are not missed.
  Future<void> initialize({required PremiumService premium}) async {
    if (_started) return;
    _started = true;

    _subscription = _iap.purchaseStream.listen(
      (purchases) => unawaited(_handlePurchases(purchases, premium)),
      onError: (Object error) {
        debugPrint('Purchase stream error: $error');
        _message = 'purchaseFailed';
        notifyListeners();
      },
    );

    try {
      _available = await _iap.isAvailable();
      if (!_available) {
        _message = 'billingUnavailable';
        notifyListeners();
        return;
      }
      final response = await _iap.queryProductDetails(PremiumConfig.productIds);
      _notFoundIds.addAll(response.notFoundIDs);
      if (response.error != null) {
        _message = 'productsNotFound';
      }
      for (final details in response.productDetails) {
        _products[details.id] = details;
      }
      notifyListeners();
      await _iap.restorePurchases();
    } catch (error) {
      debugPrint('Billing initialization failed: $error');
      _message = 'billingUnavailable';
      notifyListeners();
    }
  }

  Future<void> buy(String productId, {required PremiumService premium}) async {
    final user = Firebase.apps.isNotEmpty
        ? FirebaseAuth.instance.currentUser
        : null;
    if (user == null || user.isAnonymous) {
      throw const PremiumSignInRequiredException();
    }
    final details = _products[productId];
    if (details == null) {
      throw StateError('Product details for $productId are not loaded.');
    }
    _message = null;
    _busy = true;
    notifyListeners();
    try {
      final started = await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: details),
      );
      if (!started) {
        throw StateError('Google Play could not start the purchase.');
      }
    } catch (error) {
      _message = 'purchaseFailed';
      rethrow;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> restore({required PremiumService premium}) async {
    _message = null;
    notifyListeners();
    try {
      await _iap.restorePurchases();
      await premium.refresh();
    } catch (_) {
      _message = 'purchaseFailed';
      notifyListeners();
    }
  }

  Future<void> _handlePurchases(
    List<PurchaseDetails> purchases,
    PremiumService premium,
  ) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _verifyAndGrant(purchase, premium);
        case PurchaseStatus.pending:
          _message = 'purchasePending';
          notifyListeners();
        case PurchaseStatus.error:
          _message = 'purchaseFailed';
          await _complete(purchase);
          notifyListeners();
        case PurchaseStatus.canceled:
          _message = 'purchaseCancelled';
          await _complete(purchase);
          notifyListeners();
      }
    }
  }

  Future<void> _verifyAndGrant(
    PurchaseDetails purchase,
    PremiumService premium,
  ) async {
    try {
      final callable = FirebaseFunctions.instance.httpsCallable(
        PremiumConfig.verifyPurchaseFunction,
      );
      final result = await callable.call<Map<String, dynamic>>(
        <String, Object?>{
          'purchaseToken': purchase.verificationData.serverVerificationData,
          'productId': purchase.productID,
          'platform': defaultTargetPlatform == TargetPlatform.android
              ? 'android'
              : 'ios',
        },
      );
      final active = result.data['active'] == true;
      if (active) {
        _message = null;
        await premium.refresh();
      } else {
        _message = 'purchaseFailed';
      }
    } on FirebaseFunctionsException catch (error) {
      debugPrint('Purchase verification rejected: ${error.code}');
      _message = switch (error.code) {
        'unauthenticated' || 'permission-denied' => 'signInToPurchase',
        _ => 'purchaseFailed',
      };
    } catch (error) {
      debugPrint('Purchase verification failed: $error');
      _message = 'purchaseFailed';
    } finally {
      await _complete(purchase);
      notifyListeners();
    }
  }

  Future<void> _complete(PurchaseDetails purchase) async {
    if (!purchase.pendingCompletePurchase) return;
    try {
      await _iap.completePurchase(purchase);
    } catch (error) {
      debugPrint('Could not complete purchase transaction: $error');
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
