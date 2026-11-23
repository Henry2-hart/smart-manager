const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {onPublish} = require('firebase-functions/v2/pubsub');
const {initializeApp} = require('firebase-admin/app');
const {getFirestore, FieldValue, Timestamp} = require('firebase-admin/firestore');
const {google} = require('googleapis');

initializeApp();

const db = getFirestore();

// Keep these in sync with lib/core/premium/premium_config.dart.
const PACKAGE_NAME = 'com.metacrafts.smartmanager';
const PRODUCT_IDS = new Set(['premium_monthly', 'premium_yearly']);
const MONTHLY_ID = 'premium_monthly';
const SERVICE_ACCOUNT_SECRET = 'GOOGLE_PLAY_SERVICE_ACCOUNT_JSON';

function androidPublisher() {
  const raw = process.env[SERVICE_ACCOUNT_SECRET];
  if (!raw) {
    throw new HttpsError(
      'failed-precondition',
      'Google Play service account is not configured.',
    );
  }
  let credentials;
  try {
    credentials = JSON.parse(raw);
  } catch (_) {
    throw new HttpsError('internal', 'Google Play service account JSON is invalid.');
  }
  const auth = new google.auth.GoogleAuth({
    credentials,
    scopes: ['https://www.googleapis.com/auth/androidpublisher'],
  });
  return google.androidpublisher({version: 'v3', auth});
}

async function fetchSubscription(purchaseToken) {
  const client = androidPublisher();
  const response = await client.purchases.subscriptionsv2.get({
    packageName: PACKAGE_NAME,
    token: purchaseToken,
  });
  return response.data;
}

function lineItem(purchase) {
  return purchase.lineItems && purchase.lineItems[0];
}

function isActive(purchase) {
  const state = purchase.subscriptionState && purchase.subscriptionState.state;
  const expiry = Number((lineItem(purchase) || {}).expiryTimeMillis || 0);
  return state === 'SUBSCRIPTION_STATE_ACTIVE' && expiry > Date.now();
}

function entitlementDoc(uid) {
  return db.doc(`users/${uid}/premium/current`);
}

async function grant(uid, purchase) {
  const item = lineItem(purchase) || {};
  await entitlementDoc(uid).set({
    active: true,
    productId: item.productId || null,
    plan: item.productId === MONTHLY_ID ? 'monthly' : 'yearly',
    purchaseToken: purchase.purchaseToken,
    expiresAt: Timestamp.fromMillis(Number(item.expiryTimeMillis || 0)),
    verifiedAt: FieldValue.serverTimestamp(),
  });
}

async function revoke(uid, purchaseToken) {
  const ref = entitlementDoc(uid);
  const snapshot = await ref.get();
  const data = snapshot.data();
  // Only revoke the entitlement that belongs to this exact token so a stale
  // RTDN event cannot clear a newer subscription.
  if (snapshot.exists && data && data.purchaseToken === purchaseToken) {
    await ref.set(
      {
        active: false,
        verifiedAt: FieldValue.serverTimestamp(),
      },
      {merge: true},
    );
  }
}

/**
 * Called by the Flutter app after a Play purchase. The client never writes
 * Firestore directly: it sends the purchase token and the function asks
 * Google whether the subscription is genuinely active.
 */
exports.verifyPremiumPurchase = onCall(
  {region: 'us-central1', secrets: [SERVICE_ACCOUNT_SECRET]},
  async (request) => {
    const uid = request.auth && request.auth.uid;
    if (!uid) {
      throw new HttpsError('unauthenticated', 'You must be signed in.');
    }
    const provider = request.auth.token.firebase &&
      request.auth.token.firebase.sign_in_provider;
    if (provider === 'anonymous') {
      throw new HttpsError(
        'permission-denied',
        'Anonymous accounts cannot purchase premium.',
      );
    }

    const {purchaseToken, productId, platform} = request.data || {};
    if (typeof purchaseToken !== 'string' || purchaseToken.length === 0) {
      throw new HttpsError('invalid-argument', 'A purchase token is required.');
    }
    if (platform && platform !== 'android') {
      throw new HttpsError(
        'failed-precondition',
        'Only Google Play subscriptions are supported for premium.',
      );
    }

    let purchase;
    try {
      purchase = await fetchSubscription(purchaseToken);
    } catch (error) {
      console.error('Google Play verification failed', error);
      throw new HttpsError('internal', 'Could not verify the purchase with Google Play.');
    }

    const item = lineItem(purchase) || {};
    if (!PRODUCT_IDS.has(item.productId)) {
      throw new HttpsError('invalid-argument', 'Unknown premium product.');
    }
    if (productId && productId !== item.productId) {
      throw new HttpsError('invalid-argument', 'Product ID does not match the token.');
    }

    if (!isActive(purchase)) {
      await revoke(uid, purchaseToken);
      return {active: false};
    }

    await grant(uid, purchase);
    return {
      active: true,
      productId: item.productId,
      expiresAt: Number(item.expiryTimeMillis || 0),
    };
  },
);

/**
 * Optional but recommended: Google Play Real-time Developer Notifications.
 * Configure a Pub/Sub topic named `play-billing-rtdn` in Play Console so
 * cancellations, expirations and renewals are reflected without waiting for
 * the app to be opened.
 */
exports.handlePlayBillingRtdn = onPublish(
  {topic: 'play-billing-rtdn', secrets: [SERVICE_ACCOUNT_SECRET]},
  async (message) => {
    let payload;
    try {
      payload = JSON.parse(Buffer.from(message.data, 'base64').toString('utf8'));
    } catch (error) {
      console.error('Invalid RTDN payload', error);
      return;
    }

    const notification =
      payload.subscriptionNotification || payload.oneTimeProductNotification;
    if (!notification || !notification.purchaseToken) return;

    const purchaseToken = notification.purchaseToken;
    let purchase;
    try {
      purchase = await fetchSubscription(purchaseToken);
    } catch (error) {
      console.error('Could not refresh subscription from RTDN', error);
      return;
    }

    const item = lineItem(purchase) || {};
    if (!PRODUCT_IDS.has(item.productId)) return;

    const snapshot = await db
      .collectionGroup('premium')
      .where('purchaseToken', '==', purchaseToken)
      .get();

    const active = isActive(purchase);
    await Promise.all(
      snapshot.docs.map(async (doc) => {
        if (active) {
          await grant(doc.ref.parent.parent.id, purchase);
        } else {
          await revoke(doc.ref.parent.parent.id, purchaseToken);
        }
      }),
    );
  },
);
