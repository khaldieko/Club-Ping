#!/usr/bin/env node
// ─────────────────────────────────────────────────────────────────────────────
//  reset-emulator.js
//
//  Run against the local Firestore emulator to:
//    1. Update Club Neon to the correct testing coordinates.
//    2. Delete ALL presence docs and reset every venue's liveCount to 0.
//    3. Clear currentVenueId / currentVenueSessionId from all user docs.
//
//  Usage (emulator must be running first):
//    node scripts/reset-emulator.js
//
//  The script targets http://localhost:8080 by default.
//  Override with:  FIRESTORE_EMULATOR_HOST=192.168.1.70:8080 node scripts/reset-emulator.js
// ─────────────────────────────────────────────────────────────────────────────

process.env.FIRESTORE_EMULATOR_HOST =
  process.env.FIRESTORE_EMULATOR_HOST || "localhost:8080";

const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");

// Use application default credentials (emulator ignores auth).
initializeApp({ projectId: "clubping-19b4e" });
const db = getFirestore();

const CLUB_NEON_ID = "clubneon";

const CLUB_NEON_UPDATE = {
  name: "Club Neon",
  neighborhood: "Frisco, TX",
  lat: 33.026184,
  lng: -96.839504,
  radiusMeters: 200,
  active: true,
};

async function run() {
  console.log("── Updating Club Neon coordinates ──────────────────────────");
  await db.collection("venues").doc(CLUB_NEON_ID).set(CLUB_NEON_UPDATE, { merge: true });
  console.log(`  ✓ venues/${CLUB_NEON_ID} → lat=${CLUB_NEON_UPDATE.lat}, lng=${CLUB_NEON_UPDATE.lng}, radius=${CLUB_NEON_UPDATE.radiusMeters}m`);

  console.log("\n── Clearing all venue presence docs ────────────────────────");
  const venuesSnap = await db.collection("venues").get();
  for (const venueDoc of venuesSnap.docs) {
    const presenceSnap = await db
      .collection("venue_presence")
      .doc(venueDoc.id)
      .collection("users")
      .get();

    if (!presenceSnap.empty) {
      const batch = db.batch();
      presenceSnap.docs.forEach((d) => batch.delete(d.ref));
      await batch.commit();
      console.log(`  ✓ Deleted ${presenceSnap.size} presence doc(s) from venue=${venueDoc.id}`);
    }

    // Reset liveCount
    await db.collection("venues").doc(venueDoc.id).update({ liveCount: 0 });
    console.log(`  ✓ venues/${venueDoc.id} liveCount → 0`);
  }

  console.log("\n── Clearing venue fields from all user docs ─────────────────");
  const usersSnap = await db
    .collection("users")
    .where("currentVenueId", "!=", null)
    .get();

  if (!usersSnap.empty) {
    const batch = db.batch();
    usersSnap.docs.forEach((d) =>
      batch.update(d.ref, { currentVenueId: null, currentVenueSessionId: null })
    );
    await batch.commit();
    console.log(`  ✓ Cleared venue fields from ${usersSnap.size} user doc(s)`);
  } else {
    console.log("  ✓ No users had currentVenueId set");
  }

  console.log("\n✅ Emulator reset complete. Both users must re-select a venue.\n");
}

run().catch((err) => {
  console.error("reset-emulator.js failed:", err);
  process.exit(1);
});
