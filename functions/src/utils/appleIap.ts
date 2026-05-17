// ─────────────────────────────────────────────────────────────────────────────
//  appleIap — Apple App Store receipt verification
//  Spec: BACKEND_SPEC.md §5.4 / BUILD_GUIDE.md §15
//
//  Uses Apple's verifyReceipt endpoint (App Store Server validation).
//  Tries production first; falls back to sandbox for dev builds (status 21007).
//
//  Input:  base64-encoded receipt from StoreKit (serverVerificationData).
//  Output: { productId, transactionId } if valid.
//  Throws: Error with human-readable message on any failure.
// ─────────────────────────────────────────────────────────────────────────────

const APPLE_PRODUCTION_URL = "https://buy.itunes.apple.com/verifyReceipt";
const APPLE_SANDBOX_URL    = "https://sandbox.itunes.apple.com/verifyReceipt";

export interface AppleVerifyResult {
  productId:     string;
  transactionId: string;
}

/**
 * Verifies an iOS App Store receipt and confirms the expected product was purchased.
 *
 * @param receipt         base64-encoded receipt (PurchaseDetails.verificationData.serverVerificationData)
 * @param sharedSecret    App Store Connect app-specific shared secret
 * @param expectedProductId  the product the client claims to have purchased
 */
export async function verifyAppleReceipt(
  receipt:            string,
  sharedSecret:       string,
  expectedProductId:  string
): Promise<AppleVerifyResult> {
  // Try production first
  let data = await callVerifyReceipt(APPLE_PRODUCTION_URL, receipt, sharedSecret);

  // status 21007 → sandbox receipt sent to production; retry against sandbox
  if (data.status === 21007) {
    data = await callVerifyReceipt(APPLE_SANDBOX_URL, receipt, sharedSecret);
  }

  if (data.status !== 0) {
    throw new Error(`Apple verifyReceipt returned status ${data.status}`);
  }

  // latest_receipt_info contains all in-app transactions (newest first for consumables)
  const transactions: AppleTransaction[] =
    data.latest_receipt_info ?? data.receipt?.in_app ?? [];

  const match = transactions.find(
    (t) => t.product_id === expectedProductId
  );

  if (!match) {
    throw new Error(
      `Product ${expectedProductId} not found in Apple receipt`
    );
  }

  return {
    productId:     match.product_id,
    transactionId: match.transaction_id,
  };
}

// ── Private helpers ──────────────────────────────────────────────────────────

interface AppleTransaction {
  product_id:     string;
  transaction_id: string;
}

interface AppleVerifyResponse {
  status:              number;
  latest_receipt_info?: AppleTransaction[];
  receipt?: {
    in_app?: AppleTransaction[];
  };
}

async function callVerifyReceipt(
  url:          string,
  receiptData:  string,
  password:     string
): Promise<AppleVerifyResponse> {
  const response = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      "receipt-data":               receiptData,
      password,
      "exclude-old-transactions":   true,
    }),
  });

  if (!response.ok) {
    throw new Error(`Apple verifyReceipt HTTP error ${response.status}`);
  }

  return response.json() as Promise<AppleVerifyResponse>;
}
