/// Single source of truth for premium plan and quota configuration.
///
/// Change the product IDs here if you use different SKUs in Google Play
/// Console. The Cloud Function in `functions/index.js` must use the same IDs.
class PremiumConfig {
  PremiumConfig._();

  /// Number of report generate/share actions allowed per day on the free plan.
  static const int freeDailyReports = 3;

  /// Google Play subscription product IDs.
  static const String monthlyProductId = 'premium_monthly';
  static const String yearlyProductId = 'premium_yearly';

  static const Set<String> productIds = {monthlyProductId, yearlyProductId};

  /// Firebase callable function that verifies a Play purchase token server-side
  /// and writes the entitlement to Firestore.
  static const String verifyPurchaseFunction = 'verifyPremiumPurchase';

  /// Firestore document that is authoritative for the user's premium status.
  /// Only the Cloud Function / Admin SDK is allowed to write to it.
  static const String premiumCollection = 'premium';
  static const String premiumDocument = 'current';

  /// Firestore document holding the daily free report counter.
  static const String usageCollection = 'usage';
  static const String usageDocument = 'reports';
  static const String usageDayField = 'day';
  static const String usageCountField = 'count';

  static const String premiumPreferenceKey = 'smart_manager_premium_v1_';
  static const String usagePreferenceKey = 'smart_manager_report_usage_v1_';

  /// How long a previously verified premium status may be trusted while the
  /// device is offline. After this window the app falls back to free until it
  /// can re-check Firestore.
  static const Duration offlinePremiumGrace = Duration(days: 7);
}
