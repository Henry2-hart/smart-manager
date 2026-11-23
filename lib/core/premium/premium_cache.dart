import 'package:intl/intl.dart';

import 'premium_config.dart';

/// A locally cached copy of a premium entitlement that was previously
/// verified against Firestore.
///
/// The cache is only an offline convenience. It is bound to the Firebase user
/// that was verified and expires, so signing out or switching accounts can
/// never inherit someone else's premium status.
class PremiumCacheEntry {
  const PremiumCacheEntry({
    required this.uid,
    required this.active,
    this.plan,
    this.expiresAtMillis,
    required this.verifiedAtMillis,
  });

  final String uid;
  final bool active;
  final String? plan;
  final int? expiresAtMillis;
  final int verifiedAtMillis;

  Map<String, Object?> toJson() => <String, Object?>{
    'uid': uid,
    'active': active,
    'plan': plan,
    'expiresAtMillis': expiresAtMillis,
    'verifiedAtMillis': verifiedAtMillis,
  };

  factory PremiumCacheEntry.fromJson(Map<String, Object?> json) {
    return PremiumCacheEntry(
      uid: json['uid'] as String? ?? '',
      active: json['active'] as bool? ?? false,
      plan: json['plan'] as String?,
      expiresAtMillis: json['expiresAtMillis'] as int?,
      verifiedAtMillis:
          json['verifiedAtMillis'] as int? ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Whether this cache entry may be trusted for [currentUid] at [now].
  bool isValidFor(String? currentUid, DateTime now) {
    if (currentUid == null || currentUid.isEmpty || currentUid != uid) {
      return false;
    }
    if (!active) return false;

    final verifiedAt = DateTime.fromMillisecondsSinceEpoch(verifiedAtMillis);
    final age = now.difference(verifiedAt);
    if (age.isNegative || age > PremiumConfig.offlinePremiumGrace) {
      return false;
    }

    if (expiresAtMillis != null) {
      final expiresAt = DateTime.fromMillisecondsSinceEpoch(expiresAtMillis!);
      if (!expiresAt.isAfter(now)) return false;
    }
    return true;
  }
}

/// Locally cached daily report counter, used when Firestore is unreachable.
class ReportUsageEntry {
  const ReportUsageEntry({required this.day, required this.count});

  final String day;
  final int count;

  static String dayKey(DateTime now) => DateFormat('yyyy-MM-dd').format(now);

  int remaining(DateTime now) {
    if (day != dayKey(now)) return PremiumConfig.freeDailyReports;
    final left = PremiumConfig.freeDailyReports - count;
    return left < 0 ? 0 : left;
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'day': day,
    'count': count,
  };

  factory ReportUsageEntry.fromJson(Map<String, Object?> json) {
    return ReportUsageEntry(
      day: json['day'] as String? ?? '',
      count: json['count'] as int? ?? 0,
    );
  }
}
