# Premium / billing setup

This document explains the one-time backend configuration required for the
premium feature. No entitlement logic is trusted from the client: Google Play
tokens are verified by a Firebase Cloud Function, which is the only writer of
the Firestore entitlement document.

## What is already implemented

- Free users: **3 report generations/shares per day** (print, share and email
  all use the same counter). Monthly/yearly subscribers: unlimited.
- Ads: interstitial ads are disabled for premium users.
- Premium state: Firestore `users/{uid}/premium/current` is authoritative.
  After a successful server check a user-bound copy is cached locally in
  `SharedPreferences` so the UI survives a short offline period (7 days max).
  Signing out, switching accounts or exceeding the grace period clears it.
- Daily usage: `users/{uid}/usage/reports`, incremented atomically in Firestore
  with a local fallback when offline or for guests.
- Purchase flow: `in_app_purchase` -> callable function `verifyPremiumPurchase`
  -> Google Play Developer API -> Firestore entitlement -> app refresh.
- Guests/anonymous accounts see the free plan; buying premium prompts sign-in.

## 1. Google Play Console

1. Create two **subscriptions** with these product IDs (or change them in
   `lib/core/premium/premium_config.dart` **and** `functions/index.js`):
   - `premium_monthly`
   - `premium_yearly`
2. Add a licence tester list with your test Google accounts so you can test
   purchases without being charged.
3. Activate the products and the app release (billing only works for apps
   published on Play, using the same application ID
   `com.metacrafts.smartmanager`). The current release signing config uses
   debug keys; configure a real upload key/Play App Signing before publishing.

## 2. Service account for server-side verification

1. In Firebase Console -> Project settings -> Service accounts, generate a new
   private key, or create a Google Cloud service account with the
   `androidpublisher` API enabled.
2. Grant that service account access to the app in Google Play Console ->
   Users and permissions (usually via Google Cloud project linking).
3. Store the **entire JSON key** as a Firebase secret named
   `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`:

   ```bash
   firebase functions:secrets:set GOOGLE_PLAY_SERVICE_ACCOUNT_JSON
   ```

## 3. Firebase services

Enable **Cloud Firestore**, **Authentication** (email/password) and
**Cloud Functions**. Then deploy:

```bash
cd functions && npm install && cd ..
firebase deploy --only firestore:rules,functions
```

Firestore rules (`firestore.rules`) make the premium document read-only for
clients and restrict usage-counter writes to the signed-in owner.

## 4. Real-time Developer Notifications (recommended)

Cancellations and expirations are otherwise only noticed when the app next
refreshes its entitlement. To receive them immediately:

1. Create a Pub/Sub topic named `play-billing-rtdn` in the Firebase project.
2. In Play Console -> Monetization setup -> Real-time developer notifications,
   point it at that topic and grant Play the publish permission.
3. The `handlePlayBillingRtdn` function is already subscribed to the topic.

## 5. Test

1. Install the Play release build with a licence-tester account.
2. Buy a subscription in the app; it should immediately show *Premium is
   active*, remove ads and unlock unlimited reports.
3. Tap **Restore purchases** after reinstalling or clearing app data.
4. Verify in Firestore that `users/{uid}/premium/current` contains `active:
   true` and that a client cannot edit it (rules deny writes).

## Security notes

- The local premium cache is only used while offline and never grants premium
  to a different Firebase user. A rooted device with modified app data could
  still bypass client-side gating temporarily; if you need strict enforcement,
  add Firebase App Check and move quota enforcement behind a callable function.
- Product IDs, daily limit and the offline grace period live in
  `lib/core/premium/premium_config.dart`.
