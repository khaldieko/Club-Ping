// ─────────────────────────────────────────────────────────────────────────────
//  ClubPing Cloud Functions — entry point
//  Node.js 20 · firebase-functions v6
//
//  Build order (BACKEND_SPEC.md §14):
//    Phase 2: Auth + Verification    ← this file
//    Phase 3: Venue presence
//    Phase 4: Pings ledger
//    Phase 5: Swipe + match + chat
//    Phase 6: Session end + archive
//    Phase 7: Push notifications
// ─────────────────────────────────────────────────────────────────────────────

import { initializeApp } from "firebase-admin/app";

initializeApp();

// ── Phase 2: Auth lifecycle ───────────────────────────────────────────────────
export { onUserCreate } from "./auth/onUserCreate";
export { onUserDelete } from "./auth/onUserDelete";

// ── Phase 2: Verification ────────────────────────────────────────────────────
export { submitVerification }    from "./verification/submitVerification";
export { reviewVerification }    from "./verification/reviewVerification";
export { getVerificationImages } from "./verification/getVerificationImages";

// ── Phase 3: Venue presence ───────────────────────────────────────────────────
export { checkInToVenue }       from "./venue/checkInToVenue";
export { heartbeat }            from "./venue/heartbeat";
export { leaveVenue }           from "./venue/leaveVenue";
export { venuePresenceSweeper } from "./venue/venuePresenceSweeper";
export { sweepPresenceNow }     from "./venue/sweepPresenceNow";
export { onPresenceWrite }      from "./venue/onPresenceWrite";

// ── Phase 4: Pings ledger + refill + IAP ─────────────────────────────────────
export { grantPingRefill }      from "./pings/grantPingRefill";
export { validatePingPurchase } from "./pings/validatePingPurchase";
// debitPing is an internal helper — imported directly by swipeRight / extendChatSession

// ── Phase 5: Matching + chat ──────────────────────────────────────────────────
export { swipeRight }            from "./match/swipeRight";
export { swipeLeft }             from "./match/swipeLeft";
export { extendChatSession }     from "./match/extendChatSession";
export { endChatSession }        from "./match/endChatSession";
export { chatSessionExpirer }    from "./match/chatSessionExpirer";
export { chatSessionWarning }    from "./match/chatSessionWarning";
export { onChatSessionEnd }      from "./match/onChatSessionEnd";
export { pingRequestExpirer }    from "./match/pingRequestExpirer";

// ── Phase 7: Push notifications ───────────────────────────────────────────────
export { registerFcmToken } from "./push/registerFcmToken";
export { onChatMessage }    from "./push/onChatMessage";

// ── Phase 9: Moderation ───────────────────────────────────────────────────────
export { blockUser }   from "./moderation/blockUser";
export { unblockUser } from "./moderation/unblockUser";
export { reportUser }  from "./moderation/reportUser";

// ── Debug helpers (emulator-only) ─────────────────────────────────────────────
export { forceClearMySession } from "./match/forceClearMySession";
