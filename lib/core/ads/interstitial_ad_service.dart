import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class InterstitialAdService {
  InterstitialAdService._();

  static final instance = InterstitialAdService._();

  static const _adUnitId = 'ca-app-pub-6285531206470283/6868559932';
  static const _transactionsPerAd = 4;
  static const _naturalBreakDelay = Duration(milliseconds: 450);

  Future<void>? _initialization;
  InterstitialAd? _ad;
  int _completedTransactions = 0;
  bool _isLoading = false;
  bool _adsEnabled = true;

  /// Premium users never see ads. Called by [PremiumService] whenever the
  /// entitlement changes (including after a purchase or sign-out).
  void setAdsEnabled(bool enabled) {
    if (_adsEnabled == enabled) return;
    _adsEnabled = enabled;
    _completedTransactions = 0;
    if (!enabled) {
      _ad?.dispose();
      _ad = null;
      return;
    }
    unawaited(initialize());
  }

  Future<void> initialize() {
    if (!Platform.isAndroid || !_adsEnabled) return Future<void>.value();
    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      await MobileAds.instance.initialize();
      _loadAd();
    } on Exception catch (error, stackTrace) {
      debugPrint('Google Mobile Ads initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> showAtNaturalBreak() async {
    if (!Platform.isAndroid || !_adsEnabled) return;
    _completedTransactions++;
    if (_completedTransactions < _transactionsPerAd) return;
    _completedTransactions = 0;

    final ad = _ad;
    if (ad == null) return;
    _ad = null;

    await Future<void>.delayed(_naturalBreakDelay);
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Interstitial ad failed to show: $error');
        ad.dispose();
        _loadAd();
      },
    );
    ad.show();
  }

  void _loadAd() {
    if (_isLoading || _ad != null) return;
    _isLoading = true;
    InterstitialAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _isLoading = false;
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial ad failed to load: $error');
          _isLoading = false;
        },
      ),
    );
  }
}
