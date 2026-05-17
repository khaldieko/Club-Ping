// ─────────────────────────────────────────────────────────────────────────────
//  googleIap — Google Play Developer API purchase verification
//  Spec: BACKEND_SPEC.md §5.4 / BUILD_GUIDE.md §15
//
//  Uses Google Play Developer API v3 (purchases.products.get) to verify
//  a one-time product purchase token.
//
//  Auth: service account JSON (stored in Secret Manager).
//  Input:  packageName, productId, purchaseToken.
//  Output: { productId, orderId } if purchase state == 0 (purchased).
//  Throws: Error on invalid or cancelled purchase.
// ─────────────────────────────────────────────────────────────────────────────

import { GoogleAuth } from "google-auth-library";

const PLAY_API_BASE =
  "https://androidpublisher.googleapis.com/androidpublisher/v3/applications";

export interface GoogleVerifyResult {
  productId: string;
  orderId:   string;
}

/**
 * Verifies a Google Play in-app product purchase.
 *
 * @param packageName         Android package name (e.g. com.clubping.app)
 * @param productId           The product ID purchased (e.g. com.clubping.pings.10)
 * @param purchaseToken       Token from BillingClient (serverVerificationData)
 * @param serviceAccountJson  Service account credentials JSON string
 */
export async function verifyGooglePurchase(
  packageName:        string,
  productId:          string,
  purchaseToken:      string,
  serviceAccountJson: string
): Promise<GoogleVerifyResult> {
  // Authenticate with the service account
  const auth = new GoogleAuth({
    credentials: JSON.parse(serviceAccountJson) as object,
    scopes:      ["https://www.googleapis.com/auth/androidpublisher"],
  });

  const client      = await auth.getClient();
  const tokenResult = await client.getAccessToken();
  const accessToken = tokenResult.token;

  if (!accessToken) {
    throw new Error("Failed to obtain Google access token");
  }

  // Verify the purchase via the Play Developer REST API
  const url =
    `${PLAY_API_BASE}/${packageName}/purchases/products/${productId}/tokens/${purchaseToken}`;

  const response = await fetch(url, {
    headers: { Authorization: `Bearer ${accessToken}` },
  });

  if (!response.ok) {
    const body = await response.text();
    throw new Error(`Google Play API error ${response.status}: ${body}`);
  }

  const purchase = (await response.json()) as GoogleProductPurchase;

  // purchaseState: 0 = purchased, 1 = cancelled, 2 = pending
  if (purchase.purchaseState !== 0) {
    throw new Error(
      `Google Play purchase not valid (state: ${purchase.purchaseState})`
    );
  }

  return {
    productId,
    orderId: purchase.orderId ?? "",
  };
}

// ── Types ────────────────────────────────────────────────────────────────────

interface GoogleProductPurchase {
  purchaseState?: number;
  orderId?:       string;
  productId?:     string;
}
