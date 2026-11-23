import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ads/interstitial_ad_service.dart';
import 'premium_cache.dart';
import 'premium_config.dart';

/// Owns the app's premium entitlement state.
///
/// Firestore is the source of truth. A copy is cached locally **only after**
/// a server-side check confirmed premium, so the app can still show the right
/// UI briefly while offline. The cache is user-bound and time-limited; it is
/// never used to grant premium to a different or signed-out user.
class PremiumService extends ChangeNotifier with WidgetsBindingObserver {
  PremiumService({required this._preferences}) {
    WidgetsBinding.instance.addObserver(this);
  }

  final SharedPreferences _preferences;
  StreamSubscription<User?>? _authSubscription;

  String? _uid;
  bool _isPremium = false;
  bool _checking = true;
  String? _plan;
  int? _expiresAtMillis;
  int _remainingReports = PremiumConfig.freeDailyReports;
  String _usageDay = ReportUsageEntry.dayKey(DateTime.now());

  bool get isPremium => _isPremium;
  bool get isChecking => _checking;
  String? get plan => _plan;
  int? get expiresAtMillis => _expiresAtMillis;
  int get remainingReports =>
      _isPremium ? PremiumConfig.freeDailyReports : _remainingReports;
  String get usageDay => _usageDay;

  /// Call once from `main()` after Firebase has been initialized.
  Future<void> initialize() async {
    _restoreUsageCache(_uid);
    if (Firebase.apps.isEmpty) {
      _checking = false;
      _isPremium = false;
      InterstitialAdService.instance.setAdsEnabled(true);
      notifyListeners();
      return;
    }

    _authSubscription ??= FirebaseAuth.instance.authStateChanges().listen(
      _onAuthChanged,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Premium auth listener failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      },
    );
    await _applyUser(FirebaseAuth.instance.currentUser);
  }

  Future<void> _onAuthChanged(User? user) async {
    final uid = user?.uid;
    if (uid != _uid) {
      _uid = uid;
      _isPremium = false;
      _plan = null;
      _expiresAtMillis = null;
      _checking = true;
      _restoreUsageCache(uid);
      InterstitialAdService.instance.setAdsEnabled(true);
      notifyListeners();
    }
    await _applyUser(user);
  }

  Future<void> _applyUser(User? user) async {
    final uid = user?.uid;
    if (uid == null) {
      _uid = null;
      _isPremium = false;
      _plan = null;
      _expiresAtMillis = null;
      _checking = false;
      _restoreUsageCache(null);
      InterstitialAdService.instance.setAdsEnabled(true);
      notifyListeners();
      return;
    }
    await refresh();
  }

  /// Re-reads the authoritative entitlement from Firestore.
  ///
  /// Falls back to a previously verified, user-bound cache only when the
  /// server cannot be reached (for example while offline).
  Future<void> refresh() async {
    final user = Firebase.apps.isNotEmpty
        ? FirebaseAuth.instance.currentUser
        : null;
    final uid = user?.uid;
    if (uid == null) {
      await _applyUser(null);
      return;
    }

    _uid = uid;
    _checking = true;
    notifyListeners();

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection(PremiumConfig.premiumCollection)
          .doc(PremiumConfig.premiumDocument)
          .get(const GetOptions(source: Source.server));

      final data = snapshot.data();
      final expiresAt = _readTimestamp(data?['expiresAt']);
      final active =
          data?['active'] == true &&
          (expiresAt == null || expiresAt.isAfter(DateTime.now()));

      if (active) {
        _isPremium = true;
        _plan = data?['plan'] as String?;
        _expiresAtMillis = expiresAt?.millisecondsSinceEpoch;
        await _writePremiumCache(
          PremiumCacheEntry(
            uid: uid,
            active: true,
            plan: _plan,
            expiresAtMillis: _expiresAtMillis,
            verifiedAtMillis: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      } else {
        _isPremium = false;
        _plan = null;
        _expiresAtMillis = null;
        await _clearPremiumCache();
      }
    } on FirebaseException catch (error) {
      debugPrint('Premium entitlement read failed: ${error.code}');
      final cached = _readPremiumCache();
      final trusted = cached?.isValidFor(uid, DateTime.now()) ?? false;
      _isPremium = trusted;
      _plan = trusted ? cached?.plan : null;
      _expiresAtMillis = trusted ? cached?.expiresAtMillis : null;
    } catch (error) {
      debugPrint('Premium entitlement read failed: $error');
      final cached = _readPremiumCache();
      final trusted = cached?.isValidFor(uid, DateTime.now()) ?? false;
      _isPremium = trusted;
      _plan = trusted ? cached?.plan : null;
      _expiresAtMillis = trusted ? cached?.expiresAtMillis : null;
    }

    _checking = false;
    InterstitialAdService.instance.setAdsEnabled(!_isPremium);
    notifyListeners();
  }

  /// Consumes one daily report allowance and returns whether the action may
  /// proceed. Premium users always return `true` without consuming anything.
  ///
  /// For signed-in users the counter is incremented atomically in Firestore.
  /// Guests and offline users fall back to the local cache.
  Future<bool> consumeReportQuota() async {
    if (_isPremium) return true;

    final now = DateTime.now();
    final day = ReportUsageEntry.dayKey(now);
    final uid = _uid;
    final limit = PremiumConfig.freeDailyReports;

    if (uid != null && Firebase.apps.isNotEmpty) {
      final ref = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection(PremiumConfig.usageCollection)
          .doc(PremiumConfig.usageDocument);
      try {
        final next = await FirebaseFirestore.instance.runTransaction<int>((
          transaction,
        ) async {
          final snapshot = await transaction.get(ref);
          final data = snapshot.data();
          final current = data?[PremiumConfig.usageDayField] == day
              ? _readCount(data?[PremiumConfig.usageCountField])
              : 0;
          if (current >= limit) return -1;
          final updated = current + 1;
          transaction.set(ref, <String, Object?>{
            PremiumConfig.usageDayField: day,
            PremiumConfig.usageCountField: updated,
            'updatedAt': FieldValue.serverTimestamp(),
          });
          return updated;
        });
        if (next == -1) {
          _denyQuota(day, limit);
          return false;
        }
        _recordUsage(day, next);
        return true;
      } on FirebaseException catch (error) {
        debugPrint('Firestore report quota unavailable: ${error.code}');
      } catch (error) {
        debugPrint('Firestore report quota unavailable: $error');
      }
    }

    // Offline / guest fallback.
    final cached = _readUsageCache();
    final current = cached != null && cached.day == day ? cached.count : 0;
    if (current >= limit) {
      _denyQuota(day, limit);
      return false;
    }
    _recordUsage(day, current + 1);
    return true;
  }

  void _denyQuota(String day, int limit) {
    _writeUsageCache(ReportUsageEntry(day: day, count: limit));
    _remainingReports = 0;
    _usageDay = day;
    notifyListeners();
  }

  void _recordUsage(String day, int count) {
    _writeUsageCache(ReportUsageEntry(day: day, count: count));
    _remainingReports = count >= PremiumConfig.freeDailyReports
        ? 0
        : PremiumConfig.freeDailyReports - count;
    _usageDay = day;
    notifyListeners();
  }

  int _readCount(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }

  DateTime? _readTimestamp(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String get _premiumPreferenceKey =>
      '${PremiumConfig.premiumPreferenceKey}${_uid ?? 'guest'}';

  String get _usagePreferenceKey =>
      '${PremiumConfig.usagePreferenceKey}${_uid ?? 'guest'}';

  PremiumCacheEntry? _readPremiumCache() {
    final raw = _preferences.getString(_premiumPreferenceKey);
    if (raw == null) return null;
    try {
      return PremiumCacheEntry.fromJson(
        Map<String, Object?>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _writePremiumCache(PremiumCacheEntry entry) async {
    await _preferences.setString(
      _premiumPreferenceKey,
      jsonEncode(entry.toJson()),
    );
  }

  Future<void> _clearPremiumCache() async {
    await _preferences.remove(_premiumPreferenceKey);
  }

  ReportUsageEntry? _readUsageCache() {
    final raw = _preferences.getString(_usagePreferenceKey);
    if (raw == null) return null;
    try {
      return ReportUsageEntry.fromJson(
        Map<String, Object?>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  void _writeUsageCache(ReportUsageEntry entry) {
    unawaited(
      _preferences.setString(_usagePreferenceKey, jsonEncode(entry.toJson())),
    );
  }

  void _restoreUsageCache(String? uid) {
    final entry = _readUsageCache();
    final now = DateTime.now();
    _usageDay = ReportUsageEntry.dayKey(now);
    _remainingReports = entry?.remaining(now) ?? PremiumConfig.freeDailyReports;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && Firebase.apps.isNotEmpty) {
      unawaited(refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authSubscription?.cancel();
    super.dispose();
  }
}

/// Makes [PremiumService] available to every screen below `MaterialApp`.
class PremiumScope extends InheritedWidget {
  const PremiumScope({super.key, required this.service, required super.child});

  final PremiumService service;

  static PremiumService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<PremiumScope>();
    assert(scope != null, 'PremiumScope is missing from this context.');
    return scope!.service;
  }

  @override
  bool updateShouldNotify(PremiumScope oldWidget) =>
      service != oldWidget.service;
}

extension PremiumContext on BuildContext {
  PremiumService get premium => PremiumScope.of(this);
}
