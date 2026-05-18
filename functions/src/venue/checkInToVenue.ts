// ─────────────────────────────────────────────────────────────────────────────
//  checkInToVenue — callable CF
//  Spec: BACKEND_SPEC.md §5.3
//
//  Input:  { venueId: string, lat: number, lng: number }
//  Output: { venueSessionId: string }
//
//  Server-validates GPS position against venue radius before creating
//  presence. Client must NOT be trusted to gate this check on its own.
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore } from "firebase-admin/firestore";
import { v4 as uuidv4 } from "uuid";
import { haversineMeters } from "../utils/geo";

export const checkInToVenue = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");

  const { venueId, lat, lng } = request.data as {
    venueId: string;
    lat: number;
    lng: number;
  };

  if (!venueId || lat === undefined || lng === undefined) {
    throw new HttpsError("invalid-argument", "venueId, lat, and lng required.");
  }

  const db = getFirestore();

  // Read venue doc — server is the source of truth for coordinates
  const venueSnap = await db.collection("venues").doc(venueId).get();
  if (!venueSnap.exists) throw new HttpsError("not-found", "Venue not found.");

  const venue = venueSnap.data()!;
  // Treat missing/undefined `active` as true (matches Flutter VenueModel default).
  // Only reject venues explicitly marked active: false.
  if (venue["active"] === false) {
    throw new HttpsError("failed-precondition", "Venue is not active.");
  }

  const radiusMeters: number = (venue["radiusMeters"] as number) ?? 100;
  const distance = haversineMeters(lat, lng, venue["lat"] as number, venue["lng"] as number);

  if (distance > radiusMeters) {
    throw new HttpsError(
      "failed-precondition",
      `You are ${Math.round(distance)}m from the venue. Must be within ${radiusMeters}m.`
    );
  }

  // Read current user to check for existing check-in and get showOnRadar
  const userSnap = await db.collection("users").doc(uid).get();
  const userData = userSnap.data() ?? {};
  const existingVenueId = userData["currentVenueId"] as string | null ?? null;
  const showOnRadar = (userData["showOnRadar"] as boolean) ?? true;

  const venueSessionId = uuidv4();
  const now = new Date();
  const batch = db.batch();

  // If the user is switching venues, delete old presence doc.
  // (liveCount decrement handled by onPresenceWrite trigger.)
  if (existingVenueId && existingVenueId !== venueId) {
    const oldPresenceRef = db
      .collection("venue_presence")
      .doc(existingVenueId)
      .collection("users")
      .doc(uid);
    batch.delete(oldPresenceRef);
  }

  // Create / overwrite presence doc for new venue
  const presenceRef = db
    .collection("venue_presence")
    .doc(venueId)
    .collection("users")
    .doc(uid);

  batch.set(presenceRef, {
    uid,
    checkedInAt: now,
    lastSeenAt: now,
    lastLat: lat,
    lastLng: lng,
    venueSessionId,
    outsideRadiusSince: null,
    showOnRadar,
  });

  // Set user's current venue fields
  batch.update(db.collection("users").doc(uid), {
    currentVenueId: venueId,
    currentVenueSessionId: venueSessionId,
  });

  await batch.commit();

  return { venueSessionId };
});
