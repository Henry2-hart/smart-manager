import 'package:flutter_test/flutter_test.dart';
import 'package:smart_manager/core/premium/premium_cache.dart';
import 'package:smart_manager/core/premium/premium_config.dart';

void main() {
  final now = DateTime(2026, 1, 10, 12);

  PremiumCacheEntry entry({
    String uid = 'user-1',
    bool active = true,
    int? expiresAtMillis,
    int? verifiedAtMillis,
  }) {
    return PremiumCacheEntry(
      uid: uid,
      active: active,
      expiresAtMillis: expiresAtMillis,
      verifiedAtMillis: verifiedAtMillis ?? now.millisecondsSinceEpoch,
    );
  }

  group('PremiumCacheEntry', () {
    test('trusts a fresh cache for the same user', () {
      expect(entry().isValidFor('user-1', now), isTrue);
    });

    test('never grants premium to a different or signed-out user', () {
      expect(entry().isValidFor('user-2', now), isFalse);
      expect(entry().isValidFor(null, now), isFalse);
    });

    test('falls back to free after the offline grace period', () {
      final stale = entry().copyWithVerifiedAt(
        now.subtract(PremiumConfig.offlinePremiumGrace).millisecondsSinceEpoch -
            1000,
      );
      expect(stale.isValidFor('user-1', now), isFalse);
    });

    test('does not grant premium past the subscription expiry', () {
      final expired = entry(
        expiresAtMillis: now
            .subtract(const Duration(minutes: 1))
            .millisecondsSinceEpoch,
      );
      expect(expired.isValidFor('user-1', now), isFalse);
    });
  });

  group('ReportUsageEntry', () {
    test('reports the full allowance on a new day', () {
      const usage = ReportUsageEntry(day: '2026-01-09', count: 3);
      expect(usage.remaining(now), PremiumConfig.freeDailyReports);
    });

    test('decreases the remaining allowance and never goes negative', () {
      expect(
        const ReportUsageEntry(day: '2026-01-10', count: 1).remaining(now),
        2,
      );
      expect(
        const ReportUsageEntry(day: '2026-01-10', count: 5).remaining(now),
        0,
      );
    });
  });
}

extension on PremiumCacheEntry {
  PremiumCacheEntry copyWithVerifiedAt(int millis) => PremiumCacheEntry(
    uid: uid,
    active: active,
    plan: plan,
    expiresAtMillis: expiresAtMillis,
    verifiedAtMillis: millis,
  );
}
