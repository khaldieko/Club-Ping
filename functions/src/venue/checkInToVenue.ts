// ─────────────────────────────────────────────────────────────────────────────
//  checkInToVenue — callable CF
//  Spec: BACKEND_SPEC.md §5.3
//
//  Input:  { venueId: string, lat: number, lng: number }
//  Output: { venueSessionId: string }
//
//  Server-validates GPS position against venue radius before creating
//  presence. Client must NOT be trusted to gate this check on its own.
//
//  After the presence doc is written, a fire-and-forget sweep removes any
//  other stale docs at this venue (lastSeenAt > 15 min) so liveCount stays
//  accurate even in the emulator where the scheduled sweeper doesn't auto-run.
// ─────────────────────────────────────────────────────────────────────────────

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, Firestore } from "firebase-admin/firestore";
import { v4 as uuidv4 } from "uuid";
import { haversineMeters } from "../utils/geo";

// ── Venue-scoped stale-doc sweep ─────────────────────────────────────────────
// Removes presence docs at `venueId` whose lastSeenAt is older than 15 min,
// excluding `excludeUid` (the user who just checked in).
// liveCount is decremented automatically by onPresenceWrite triggers.
async function sweepStaleAtVenue(
  db: Firestore,
  venueId: string,
  excludeUid: string
): Promise<void> {
  const HEARTBEAT_TIMEOUT_MS = 15 * 60 * 1000;
  const cutoff = new Date(Date.now() - HEARTBEAT_TIMEOUT_MS);

  const staleSnap = await db
    .collection("venue_presence")
    .doc(venueId)
    .collection("users")
    .where("lastSeenAt", "<=", cutoff)
    .get();

  const toEvict = staleSnap.docs.filter((d) => d.id !== excludeUid);
  if (toEvict.length === 0) return;

  // Delete presence docs; onPresenceWrite handles liveCount.
  const batch = db.batch();
  toEvict.forEach((doc) => batch.delete(doc.ref));
  await batch.commit();

  // Clear currentVenueId on evicted users so they don't think they're still in.
  await Promise.allSettled(
    toEvict.map(async (doc) => {
      const evictedUid = doc.data()["uid"] as string;
      try {
        const userSnap = await db.collection("users").doc(evictedUid).get();
        if (userSnap.data()?.["currentVenueId"] === venueId) {
          await db.collection("users").doc(evictedUid).update({
            currentVenueId: null,
            currentVenueSessionId: null,
          });
        }
      } catch {
        // Best-effort; don't fail the sweep if one user update fails.
      }
    })
  );

  console.log(
    `checkInToVenue sweep: evicted ${toEvict.length} stale doc(s) at venue=${venueId}`
  );
}

// ── Main handler ─────────────────────────────────────────────────────────────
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
    batch.delete(
      db.collection("venue_presence").doc(existingVenueId).collection("users").doc(uid)
    );
  }

  // Create / overwrite presence doc for new venue.
  // Always a full overwrite so every login starts a clean session.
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

  // Update user's current venue fields
  batch.update(db.collection("users").doc(uid), {
    currentVenueId: venueId,
    currentVenueSessionId: venueSessionId,
  });

  await batch.commit();

  // Fire-and-forget: clean up other stale docs at this venue.
  // This keeps liveCount accurate in the emulator (no scheduled sweeper)
  // and on real devices after crashes or force-quits.
  sweepStaleAtVenue(db, venueId, uid).catch((err) =>
    console.error("checkInToVenue sweepStaleAtVenue error:", err)
  );

  return { venueSessionId };
});
