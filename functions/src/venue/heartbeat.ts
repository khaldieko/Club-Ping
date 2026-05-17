// ─────────────────────────────────────────────────────────────────────────────
//  heartbeat — callable CF (~30s cadence from client)
//  Spec: BACKEND_SPEC.md §5.3
//
//  Input:  { lat: number, lng: number }
//  Output: { status: string, isInside?: boolean }
//
//  Updates lastSeenAt and manages outsideRadiusSince.
//  Does NOT evict the user — that's venuePresenceSweeper's job.
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore } from "firebase-admin/firestore";
import { haversineMeters } from "../utils/geo";

export const heartbeat = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");

  const { lat, lng } = request.data as { lat: number; lng: number };
  if (lat === undefined || lng === undefined) {
    throw new HttpsError("invalid-argument", "lat and lng required.");
  }

  const db = getFirestore();

  // Read user to find current venue
  const userSnap = await db.collection("users").doc(uid).get();
  const venueId = userSnap.data()?.["currentVenueId"] as string | null ?? null;
  if (!venueId) return { status: "not-checked-in" };

  // Read venue coordinates
  const venueSnap = await db.collection("venues").doc(venueId).get();
  if (!venueSnap.exists) return { status: "venue-not-found" };

  const venue = venueSnap.data()!;
  const radiusMeters: number = (venue["radiusMeters"] as number) ?? 100;
  const distance = haversineMeters(lat, lng, venue["lat"] as number, venue["lng"] as number);
  const isInside = distance <= radiusMeters;

  // Read current presence doc
  const presenceRef = db
    .collection("venue_presence")
    .doc(venueId)
    .collection("users")
    .doc(uid);

  const presenceSnap = await presenceRef.get();
  if (!presenceSnap.exists) return { status: "not-checked-in" };

  const presenceData = presenceSnap.data()!;
  const update: Record<string, unknown> = {
    lastSeenAt: new Date(),
    lastLat: lat,
    lastLng: lng,
  };

  if (isInside) {
    // Clear the grace period clock when user returns inside
    update["outsideRadiusSince"] = null;
  } else if (!presenceData["outsideRadiusSince"]) {
    // First heartbeat outside radius — start the 10-minute grace clock
    update["outsideRadiusSince"] = new Date();
  }
  // If already outside with outsideRadiusSince set, leave it unchanged
  // so the sweeper measures from when they first left.

  await presenceRef.update(update);

  return { status: "ok", isInside };
});
