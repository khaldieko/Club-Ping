# ClubPing — Backend Build Specification

**Version:** 1.0
**Last updated:** May 6, 2026
**Owner:** Diego Akinwole (product)
**Audience:** Backend engineer

---

## 1. What ClubPing is

ClubPing is a location-gated dating app — "Tinder for the club, only works inside." A user can only see and be seen by other users who are physically present in the same supported venue. Connections are time-boxed (a chat session lasts 20 minutes by default, extendable with in-app currency called **pings**), and the entire match history wipes when the chat session ends. The product bet is that physical co-presence + a hard time limit produces higher-intent matches and faster IRL meetups than traditional dating apps.

The Flutter client is largely built. The backend is **not yet built**. Today, Discover, Pings (chat), matching, and venue presence all run on hardcoded in-memory mock data (`kMockProfiles`, `kMockMatches`, `BlockedUsersStore`, a single hardcoded GPS point in `geofence_service.dart`). Firebase Auth + a `users` collection in Firestore are wired for sign-up only. The job of the backend engineer is to replace every mocked subsystem with a real Firebase backend (Firestore + Cloud Functions + Storage + FCM) that enforces the product rules in Section 3.

---

## 2. Tech stack and architecture

The client is **Flutter** (Dart 3.3+). The backend platform is **Firebase**:

| Layer | Service | What it does |
|---|---|---|
| Auth | Firebase Auth | Apple Sign-In, Email+Password, Phone (currently stubbed via anonymous auth — see Gap Analysis) |
| Database | Cloud Firestore | All app state: users, venues, presence, ping requests, matches, chat sessions, messages, verification, transactions, reports, blocks |
| File storage | Firebase Storage | Profile photo, ID document, selfie |
| Server logic | Cloud Functions for Firebase (Node.js or Python) | Anything that must be trusted: ping debits, mutual-match detection, chat-session lifecycle, geofence validation, scheduled expirations, IAP receipt validation |
| Push | Firebase Cloud Messaging (FCM) | Match, message, session-expiry-warning, venue-detected notifications |
| In-app purchases | Apple StoreKit + Google Play Billing | Sold via the platform stores; receipts validated server-side and credited to the user's `pings` balance |
| Geolocation | Client-side `geolocator` (Flutter package) + server-side validation | Client reports lat/lng on check-in; server validates against the venue's GPS radius |

### High-level data flow

```
Flutter client  ──auth──▶  Firebase Auth
       │
       ├──reads/writes──▶  Cloud Firestore  ◀──writes──  Cloud Functions (trusted)
       │                                                         ▲
       ├──photo/ID upload──▶  Firebase Storage                    │
       │                                                         │
       ├──FCM token────────▶  users/{uid}.fcmTokens               │
       │                                                         │
       └──IAP receipt──▶  CF: validatePingPurchase  ──────────────┘
                                  │
                                  ▼
                          Apple/Google receipt verification API
```

Anything that must be trusted (debiting pings, creating matches, starting chat sessions, expiring requests, awarding currency, approving verifications) runs in Cloud Functions, **never** as a direct client write. Firestore security rules enforce that those collections are not client-writable on the relevant fields.

---

## 3. Product rules (canonical)

These are the product-level rules the backend must enforce. They override anything implied by the current mocked client code.

### 3.1 Discoverability

Inside the Discover tab, a user sees other users who satisfy **all** of the following:

1. Currently checked-in to the same venue as the viewer.
2. Match the viewer's **gender preference** filter.
3. Match the viewer's **age range** filter.
4. Have `showOnRadar = true`.
5. Are **not currently in an active chat session** (active match in progress).
6. Are not blocked by the viewer and have not blocked the viewer.
7. The viewer has not previously swiped (left or right) on them this venue-session, **except** for users who right-swiped on the viewer (those are re-prioritized — see 3.3).

Sexual orientation is **not** used as a filter. The user shows whomever they choose to see, regardless of the other person's orientation. Orientation is a profile display field only.

### 3.2 Pings (in-app currency)

A **ping** is the app's only currency. It is used for two things:

1. **Sending a like (right-swipe).** Each right-swipe debits 1 ping. Left-swipes (pass) are free.
2. **Extending a chat session.** Default chat session = 20 minutes. Each 10-minute extension costs 1 ping.

A ping right-swipe creates a **ping request** that expires after **6 hours** if the recipient has not responded. The current client gives every new user 10 free pings on signup and tops up to 10 every 6 hours if below 10 (`MainShell._startRefillTimer`). Treat that refill rule as canonical until product says otherwise. Additional pings are bought via the in-app store (`ping_store_screen.dart`).

### 3.3 Discover priority queue (the matching shortcut)

Standard "swipe through everyone in the venue" is too slow when the room is full. ClubPing surfaces incoming likes first.

**Rule:** When User A right-swipes User B, User A's profile card is inserted at the **front of User B's Discover queue** (next card up). User B sees User A on their next swipe. If User B also right-swipes, it's a mutual match and a chat session begins immediately. If User B left-swipes, the ping request is consumed and User A is notified per standard logic.

This is a per-viewer, per-venue-session ordered queue. The viewer's queue must be re-fetched / re-ordered any time another user right-swipes on them.

**Resume semantics:** While a user is in an active chat session, they are removed from everyone's Discover queue (rule 3.1.5). Their own incoming-like queue continues to grow in the background — anyone in the venue who right-swipes on them while they are in chat gets queued. When their chat session ends and they choose "stay on radar" (see 3.4), their Discover queue resumes from where it left off — same in-flight pending likes, in the same order. Likes that came in during the chat are appended in arrival order behind any unread likes that were already queued before the session started.

**Concrete example.** User A has 5 unanswered incoming pings (queued in order P1..P5) when they open Discover. User A swipes right on P1 → mutual match → chat session begins. While the session is active, P6 right-swipes on User A. The session ends after 20 minutes. User A picks "stay on radar." User A's next Discover view is P2, P3, P4, P5, P6, then anyone else they haven't seen, **excluding** any of P2..P6 who are now themselves in a chat session, who toggled themselves off radar, who already left the venue, or whose 6-hour ping request expired during User A's chat.

### 3.4 Chat session lifecycle

A chat session is the only time two users can message each other. A session has these states:

| State | Trigger |
|---|---|
| `active` | Both users right-swiped (mutual). 20-minute countdown starts. |
| `extended` | Either user spent a ping to add 10 minutes. (Multiple extensions allowed.) |
| `ended_timeout` | Countdown hit zero. |
| `ended_manual` | Either user tapped "End session." |
| `ended_block` | Either user blocked the other. |

When a session ends, the recipient sees a **radar prompt**: "Stay discoverable to others in the venue?" Yes → user remains in the Discover pool of the venue. No → user goes off radar but stays checked-in (they can re-toggle from Settings → Profile). The current client already implements this UX (`_showRadarPrompt` in `main_shell.dart`).

**Chat continuation outside the venue.** Once a chat session is active, the time-out — not the geofence — controls when it ends. If a user steps outside the venue during an active chat, the chat keeps running until the timer expires. The user can still send messages and extend with pings. They cannot, however, start a new session from outside the venue.

**Chat history.** Messages are stored on the server during the session for delivery. **The instant the session ends, all messages from that session are deleted from the user-readable view.** Neither user can read the chat after it ends. For abuse moderation we retain chat content in a separate `archived_messages` collection that is not readable by any client (admin-only). Retention period for archives: TBD with legal — recommend 90 days unless a report is filed against the conversation.

### 3.5 Geofencing and venue check-in

The app supports a list of venues stored in Firestore (`venues/`). Each venue has a center lat/lng and a radius (default 100m, but per-venue configurable). On Discover-tab open, the client presents a **venue picker** showing only venues the user is currently inside (per device GPS).

Once the user selects a venue, the client posts a check-in to `venue_presence/{venueId}/users/{uid}` and starts polling its location every ~30s (and on app foreground). The Cloud Function watching presence writes validates that the device's reported position is actually inside the radius. (The client must not be trusted to gate this on its own — that's how someone outside fakes presence.)

**Leaving the venue.** When the client detects the user has been outside the radius for more than a brief grace (e.g. >60s of GPS readings outside, to absorb noise), it notifies the user that they are no longer in the venue and starts a **10-minute return timer**. During this 10 minutes:

- The user remains in the Discover pool.
- Their already-sent ping requests for this venue-session are kept.
- An active chat session, if any, continues to run as described in 3.4.

If the user returns inside the radius within 10 minutes, the timer resets and nothing else changes. If 10 minutes elapse without return, the **leave-venue cleanup** runs:

- The user is removed from `venue_presence/{venueId}/users/{uid}`.
- The user is hidden from all other users' Discover queues for this venue.
- All of the user's outgoing ping requests for this venue-session are cancelled. The pings spent are **not** refunded by default (see open question OQ-3 in §13). On the next check-in to a venue, the user starts with a clean slate.
- Active chat sessions continue (timer still rules).

### 3.6 Verification

To form **any chat session**, both users must be ID+selfie-verified. Browsing, swiping, and sending ping requests are unrestricted before verification. The block fires only at the moment a mutual match is about to start a chat — if either user is unverified, the system blocks chat creation and sends them through the verification flow.

The verification flow is one-time per account.

1. User taps "Get verified" (post-signup nudge or on the first time they hit the chat block).
2. User uploads a government-ID photo and a selfie. Both go to Firebase Storage under `verifications/{uid}/`.
3. A Firestore doc `verifications/{uid}` is created with status `pending`, timestamp, and storage paths.
4. **Browsing immediately unlocks.** The user does not have to wait for moderator approval to keep using the app. They are flagged `verificationSubmitted: true` and can resume chatting immediately upon submission.
5. Moderators review (target SLA: within 6 hours). On approval, the user gets a blue checkmark on their profile (`verified: true`) and the verification submission is closed. On rejection, the user is asked to redo the upload. While in `rejected` state, they cannot chat until they resubmit.

Once `verified: true`, the user is permanently verified — no re-verification needed.

### 3.7 Push notifications

The user must receive a push when:

- A mutual match forms (a chat session was just created with them).
- They get a new chat message during an active session.
- Their active chat session has 2 minutes left (warning to extend or wrap up).
- The app detects (background location) that the user has entered the radius of a supported venue. (This is the "you're at VOID — open the app to start matching" notification.)

### 3.8 Profile and content rules

- A user has exactly **one** profile photo. The photo on the Discover card is the same photo as the profile photo. (No photo carousel.)
- Minimum age: **18**. Verified by the signup age step and re-validated against ID during verification.
- Profile fields: `displayName`, `age`, `gender`, `pronouns`, `bio`, `vibeTags` (≤5, from `kPersonalityTags`), `photoUrl`, `gender`, `showGender`, `orientation`, `showOrientation`, `interestedIn` (gender filter for Discover).

### 3.9 Venue dashboard counts

Each venue's "live count" (the number of currently checked-in users) must be visible to **both** users inside the venue and users outside. A user outside the venue uses this to decide whether it's worth showing up. Implementation: `venues/{venueId}.liveCount` updated by the presence-aggregation Cloud Function on each check-in/leave.

---

## 4. Firestore data model

All collections are top-level unless noted. `{uid}` is the Firebase Auth user ID. All timestamps are Firestore `Timestamp`. Subcollections are written `parent/{id}/sub/{id}`.

### 4.1 `users/{uid}`

Single doc per user. Mostly client-readable for own doc; selectively readable by others (only public profile fields exposed via security rules).

| Field | Type | Notes |
|---|---|---|
| `uid` | string | Mirror of doc id, for queries |
| `displayName` | string | First name only |
| `email` | string | Empty for phone-only users |
| `phone` | string | Empty for email-only users |
| `age` | int | ≥18 enforced at signup |
| `dob` | timestamp | Optional. Captured during ID verification. |
| `gender` | string | `Man` / `Woman` / `Beyond Binary` / `Prefer not to say` |
| `pronouns` | string | Free text, default `they/them` |
| `orientation` | string | Free text. Display only — not used for matching. |
| `showGender` | bool | Display gender on Discover card? |
| `showOrientation` | bool | Display orientation on Discover card? |
| `bio` | string | ≤200 chars |
| `vibeTags` | array<string> | Up to 5 from `kPersonalityTags` |
| `photoUrl` | string | Public download URL from Storage |
| `interestedIn` | string | Gender filter for Discover: `Men` / `Women` / `Everyone` |
| `ageRange` | map | `{min: int, max: int}` for Discover filter |
| `verified` | bool | Mod-approved |
| `verificationSubmitted` | bool | User has uploaded ID+selfie |
| `verificationStatus` | string | `unsubmitted` / `pending` / `approved` / `rejected` |
| `setupComplete` | bool | Finished signup flow |
| `pings` | int | Current ping balance |
| `lastPingRefillAt` | timestamp | For 6h refill logic |
| `currentVenueId` | string\|null | Venue the user is currently checked-in to |
| `currentVenueSessionId` | string\|null | Per-checkin token to scope queues/swipes |
| `showOnRadar` | bool | Discoverable in current venue session? |
| `activeChatSessionId` | string\|null | Set while in chat |
| `fcmTokens` | array<string> | Per-device FCM tokens |
| `blockedUserIds` | array<string> | For client convenience; canonical store is `blocks/` |
| `createdAt` | timestamp | Server timestamp |
| `authMethod` | string | `apple` / `email` / `phone` |

### 4.2 `venues/{venueId}`

Owned by the ops/admin team — backend writes only.

| Field | Type | Notes |
|---|---|---|
| `name` | string | Display name |
| `neighborhood` | string | Display |
| `lat` | double | Center |
| `lng` | double | Center |
| `radiusMeters` | int | Default 100 |
| `liveCount` | int | Aggregated by Cloud Function |
| `active` | bool | Soft-disable a venue without deleting it |
| `timezone` | string | IANA, e.g. `America/Chicago` |
| `createdAt` | timestamp | |

### 4.3 `venue_presence/{venueId}/users/{uid}`

Subcollection. One doc per checked-in user per venue. Deleted by Cloud Function when the user leaves (immediately on manual leave, or after 10-minute grace on geofence-out).

| Field | Type |
|---|---|
| `uid` | string |
| `checkedInAt` | timestamp |
| `lastSeenAt` | timestamp |
| `lastLat` | double |
| `lastLng` | double |
| `venueSessionId` | string |
| `outsideRadiusSince` | timestamp\|null |
| `showOnRadar` | bool |

### 4.4 `ping_requests/{requestId}`

A right-swipe. Created by `swipeRight` Cloud Function. Read by both ends.

| Field | Type | Notes |
|---|---|---|
| `fromUid` | string | Sender |
| `toUid` | string | Recipient |
| `venueId` | string | Where it happened |
| `venueSessionId` | string | Recipient's current venue-session for queue scoping |
| `status` | string | `pending` / `matched` / `passed` / `expired` / `cancelled` |
| `createdAt` | timestamp | |
| `expiresAt` | timestamp | `createdAt + 6h` |
| `respondedAt` | timestamp\|null | |

Composite indexes needed: `(toUid, status, createdAt asc)` for the recipient's priority queue, `(venueId, status)` for sweepers, `(fromUid, status)`.

### 4.5 `matches/{matchId}`

Created by `swipeRight` when a mutual right-swipe is detected. Triggers chat session creation.

| Field | Type |
|---|---|
| `userIds` | array<string> | Two uids, sorted alphabetically |
| `userA` / `userB` | string | Convenience |
| `venueId` | string |
| `createdAt` | timestamp |
| `chatSessionId` | string |

`matches` is permanent (does not expire) but is not user-readable after the chat session ends. We keep it for analytics and abuse trace.

### 4.6 `chat_sessions/{sessionId}`

| Field | Type |
|---|---|
| `matchId` | string |
| `userIds` | array<string> | Sorted |
| `venueId` | string |
| `state` | string | `active` / `ended_timeout` / `ended_manual` / `ended_block` |
| `startedAt` | timestamp |
| `endsAt` | timestamp | Updated on each extension |
| `endedAt` | timestamp\|null |
| `extensionsCount` | int | Pings spent on extensions |
| `extendedBy` | array<string> | uids who paid for extensions |

### 4.7 `chat_sessions/{sessionId}/messages/{messageId}`

Subcollection. **Deleted by `endChatSession` Cloud Function** the instant the session ends (with content copied to `archived_messages` first).

| Field | Type |
|---|---|
| `senderId` | string |
| `text` | string |
| `mediaUrl` | string\|null |
| `mediaType` | string\|null | `image` / `video` |
| `createdAt` | timestamp |
| `readBy` | array<string> | uids who have read this message |

### 4.8 `archived_messages/{sessionId}/messages/{messageId}`

**Admin-only readable** (security rule denies all client reads). Mirror of `chat_sessions/.../messages` written at session-end. Retained per legal policy. Used for moderation review on report.

### 4.9 `verifications/{uid}`

| Field | Type |
|---|---|
| `status` | string | `pending` / `approved` / `rejected` |
| `idDocPath` | string | Storage path |
| `selfiePath` | string | Storage path |
| `submittedAt` | timestamp |
| `reviewedAt` | timestamp\|null |
| `reviewerUid` | string\|null | Mod uid |
| `rejectionReason` | string\|null |

### 4.10 `ping_transactions/{txnId}`

Append-only ledger. Source of truth for `users.pings` (which is a denormalized cache).

| Field | Type | Notes |
|---|---|---|
| `uid` | string | |
| `delta` | int | + for credit, − for debit |
| `reason` | string | `signup_grant` / `refill` / `swipe` / `extend_chat` / `purchase` / `refund` |
| `refId` | string\|null | id of related ping_request, chat_session, or IAP receipt |
| `productId` | string\|null | IAP product, e.g. `pings_50` |
| `platform` | string\|null | `ios` / `android` |
| `receiptHash` | string\|null | Idempotency key for IAP |
| `createdAt` | timestamp | |

Idempotency: enforce uniqueness on `(uid, receiptHash)` for purchase rows so retried IAP webhooks don't double-credit.

### 4.11 `reports/{reportId}`

| Field | Type |
|---|---|
| `reporterUid` | string |
| `reportedUid` | string |
| `chatSessionId` | string\|null |
| `reason` | string |
| `description` | string |
| `createdAt` | timestamp |
| `state` | string | `open` / `actioned` / `dismissed` |
| `reviewerUid` | string\|null |

### 4.12 `blocks/{blockerUid}_{blockedUid}`

Doc id = composite of both uids. Bidirectional check (the security rule and Discover query both check from both sides).

| Field | Type |
|---|---|
| `blockerUid` | string |
| `blockedUid` | string |
| `createdAt` | timestamp |

---

## 5. Cloud Functions catalog

All listed functions are Cloud Functions for Firebase. Triggers are mostly Firestore document writes, scheduled (cron), or HTTPS callable. Names below are suggestions.

### 5.1 Auth and lifecycle

**`onUserCreate` (auth trigger)**
After Firebase Auth user is created. Initializes `users/{uid}` with defaults (pings = 10, setupComplete = false, etc.) if not present, and writes a `signup_grant` ledger row.

**`onUserDelete` (auth trigger)**
Cascades: deletes `users/{uid}`, `verifications/{uid}`, removes from any `venue_presence`, marks open `ping_requests` as `cancelled`, force-ends any active chat session, removes from any `matches` user lookups.

### 5.2 Verification

**`submitVerification` (callable)**
Input: `{ idDocStoragePath, selfieStoragePath }`. Creates `verifications/{uid}` with status `pending`, sets `users/{uid}.verificationSubmitted = true`. **Returns immediately** — user can resume browsing without waiting on the mod team.

**`reviewVerification` (callable, admin-only)**
Input: `{ uid, decision: 'approved'|'rejected', reason? }`. Updates `verifications/{uid}` and sets `users/{uid}.verified = (decision === 'approved')`. Sends a push to the user.

### 5.3 Venue presence and geofence

**`checkInToVenue` (callable)**
Input: `{ venueId, lat, lng }`. Server computes distance to venue center; rejects if outside radius. Creates `venue_presence/{venueId}/users/{uid}`, increments `venues/{venueId}.liveCount`, sets `users/{uid}.currentVenueId` and a freshly-generated `currentVenueSessionId`. Writes a `radar_on` flag based on the user's last setting. Returns the venue session id.

**`heartbeat` (callable, called every ~30s by client)**
Input: `{ lat, lng }`. Updates `lastSeenAt`, `lastLat`, `lastLng` on the presence doc. If location is outside the radius, sets `outsideRadiusSince` to now (if not already set). If location is back inside, clears `outsideRadiusSince`. **Does not** remove the user — that's the sweeper's job.

**`leaveVenue` (callable)**
Manual leave. Removes the presence doc, decrements `liveCount`, cancels outgoing pending `ping_requests` for the venue session, clears `currentVenueId`. Active chat session, if any, is left running.

**`venuePresenceSweeper` (scheduled, every 1m)**
For each presence doc with `outsideRadiusSince` older than 10 minutes, performs the same steps as `leaveVenue`. Sends a push notification "You've left the venue. Come back to keep matching."

**`onPresenceWrite` (Firestore trigger on `venue_presence/{venueId}/users/{uid}`)**
On create/delete, recomputes `venues/{venueId}.liveCount`. Atomic counter.

### 5.4 Pings (currency)

**`grantPingRefill` (scheduled, every 1h)**
For each user with `pings < 10` and `lastPingRefillAt` older than 6h, top up to 10 and write a `refill` ledger row. (The current client refills client-side; move that to server so it survives app close.)

**`validatePingPurchase` (callable)**
Input: `{ platform, productId, receipt }`. Calls Apple/Google receipt APIs server-side. On success, writes a `purchase` ledger row (with `receiptHash` for idempotency) and increments `users/{uid}.pings`. On replay/dup, returns the same result without double-crediting.

### 5.5 Matching and chat

**`swipeRight` (callable)**
Input: `{ targetUid, venueId }`.

1. Verify caller has `currentVenueId == venueId` (server reads presence doc).
2. Verify caller has `pings >= 1`. Reject if not.
3. Verify caller and target are not blocked relative to each other.
4. Verify target is in the same venue session and `showOnRadar = true`.
5. Atomic transaction:
   - Decrement `users/{uid}.pings` by 1, write `swipe` ledger row.
   - Check if a matching `ping_request` already exists in the **other** direction (`fromUid = target, toUid = caller, status = pending`). If yes → mutual match: create `match`, create `chat_session`, set both users' `activeChatSessionId`, mark both ping requests as `matched`. Push to both users.
   - If no: create `ping_requests/{requestId}` with status `pending` and `expiresAt = now + 6h`. The recipient is **not** notified by push — incoming likes are silent until the recipient opens Discover or there's a mutual match.
6. Push to recipient: insertion at front of their Discover queue (handled by client's listener on `ping_requests` where `toUid == me`).

**`swipeLeft` (callable)**
Input: `{ targetUid, venueId }`. Free. Records the pass in a `swipes` collection (or just sets `status = passed` on any existing inbound request from that target) so the swiper doesn't see them again this venue session.

**`extendChatSession` (callable)**
Input: `{ sessionId }`. Verifies session is active, debits 1 ping, adds 10 minutes to `endsAt`, writes `extend_chat` ledger row. Returns new `endsAt`.

**`endChatSession` (callable)**
Input: `{ sessionId, reason: 'manual'|'block' }`. Verifies caller is a participant. Sets `state` and `endedAt`. Triggers `onChatSessionEnd`.

**`chatSessionExpirer` (scheduled, every 1m)**
For each `chat_sessions` with `state == active` and `endsAt < now`, set `state = ended_timeout`. Triggers `onChatSessionEnd`.

**`chatSessionWarning` (scheduled, every 1m)**
For each `chat_sessions` with `state == active` and `endsAt - now ∈ [110s, 130s]`, send a "2 minutes left" push to both users. (Use a per-session `warningSentAt` field to avoid duplicates.)

**`onChatSessionEnd` (Firestore trigger on `chat_sessions/{id}` write where state changed to ended)**

1. Copy all `messages/*` to `archived_messages/{sessionId}/messages/*`.
2. Delete all `messages/*` (or set TTL to immediate).
3. Clear `users/{uid}.activeChatSessionId` for both participants.
4. Mark any unrelated `ping_requests` from these two users to each other as resolved.
5. Send the **radar prompt** push (the client's `_RadarPromptDialog` should be triggered by a foreground notification or by the user's listener seeing their own session end).

### 5.6 Moderation

**`reportUser` (callable)**
Creates a `reports` doc.

**`blockUser` (callable)**
Creates `blocks/{a_b}` and the symmetric `blocks/{b_a}`. Force-ends any chat session between the two with reason `ended_block`.

---

## 6. Realtime listeners (client-side)

The Flutter client subscribes to these query streams. The backend's job is to make sure security rules allow exactly these reads and nothing more.

| Listener | Query | Purpose |
|---|---|---|
| **My profile** | `doc(users/{me})` | Pings balance, verification state, active session, radar toggle |
| **Discover queue** | `collection(ping_requests).where('toUid','==',me).where('status','==','pending').where('venueSessionId','==', myVenueSessionId).orderBy('createdAt')` | The priority slice. Client merges with the venue-roster query below. |
| **Venue roster** | `collection(venue_presence/{venueId}/users).where('showOnRadar','==',true)` | The rest of the discoverable pool (filtered client-side by gender/age preference; the corresponding profile docs are fetched in batches). For privacy, return only `{uid}` and let the client fetch the public profile slice. |
| **Active chat session** | `doc(chat_sessions/{activeChatSessionId})` | `state`, `endsAt` for the countdown. |
| **Chat messages** | `collection(chat_sessions/{id}/messages).orderBy('createdAt')` | Live message stream. Stops being readable the moment session ends. |
| **Venue live counts** | `collection(venues).where('active','==',true)` | For the venue picker and the dashboard counts (visible inside and outside the venue). |

---

## 7. Security rules sketch

Treat this as the spine of the rules; the engineer will harden it.

```
users/{uid}:
  read: signed-in
  create: false (Cloud Function only)
  update (own doc): only fields in PROFILE_EDITABLE = [displayName, bio, vibeTags,
         pronouns, gender, showGender, orientation, showOrientation, photoUrl,
         interestedIn, ageRange, showOnRadar, fcmTokens]
  All other fields (pings, verified, verificationStatus, currentVenueId,
         currentVenueSessionId, activeChatSessionId, ...) are Cloud Function only.

venues/{vid}: read: signed-in. write: false (admin-only via console/CF).

venue_presence/{vid}/users/{uid}: read: signed-in. write: false (CF only).

ping_requests/{rid}: read: only fromUid or toUid. write: false (CF only).

matches/{mid}: read: only userIds. write: false (CF only).

chat_sessions/{sid}: read: only userIds AND state == 'active'. write: false (CF only).

chat_sessions/{sid}/messages/{mid}:
  read: only userIds AND parent state == 'active'.
  create: only senderId == request.auth.uid AND parent state == 'active'.
  update/delete: false.

archived_messages/**: read: false (admin only). write: CF only.

verifications/{uid}: read: only own. write: false (CF only).

ping_transactions/**: read: only where uid == request.auth.uid. write: false (CF only).

reports/{rid}: create: signed-in (with reporterUid == auth.uid). read/update: admin only.

blocks/{a_b}: read: signed-in if a or b == auth.uid. write: false (CF only).
```

A signed-in user must never be able to write to anything that affects pings, match state, or another user's data.

---

## 8. Push notifications

Use FCM with topic-less, token-based delivery. Maintain `users/{uid}.fcmTokens` as an array (multi-device). On token refresh, the client upserts into this array; on logout, removes the current token.

Notification taxonomy:

| Event | Title | Body | Deep link |
|---|---|---|---|
| Mutual match | "It's a ping! 💜" | "{name} matched with you. 20 minutes starting now." | `clubping://chat/{sessionId}` |
| New message | "{name}" | "{message preview, ≤80 chars}" | `clubping://chat/{sessionId}` |
| Session expiring | "2 minutes left with {name}" | "Tap to extend for 1 ping." | `clubping://chat/{sessionId}` |
| Venue detected (geofence-in, while app is closed) | "{venueName} is poppin'" | "{liveCount} people inside right now. Open ClubPing." | `clubping://venue/{venueId}` |
| Verification approved | "You're verified" | "Tap to start chatting." | `clubping://profile` |
| Verification rejected | "Verification needs a redo" | "{rejectionReason}" | `clubping://verify` |

The "venue detected" push requires Android/iOS background geofencing, which is **not** in the Flutter client today. Recommend the engineer wire this via the `flutter_background_geolocation` package or native geofencing APIs. Until then, treat this notification as a v1.1 follow-up.

---

## 9. In-app purchases (pings)

Pings are sold via the iOS App Store and Google Play. Flow:

1. Client opens `PingStoreScreen`, displays product tiles (e.g. `pings_10`, `pings_50`, `pings_unlimited_24h`).
2. User taps a product → client invokes the platform IAP SDK and gets a receipt token on success.
3. Client calls `validatePingPurchase` with the receipt.
4. Cloud Function verifies with Apple/Google, then writes the `ping_transactions` row and increments `users.pings`. Idempotent on `receiptHash`.
5. Client refreshes from the listener on its own `users/{uid}` doc.

**Refunds** are out of scope for v1 — direct users to App Store / Play Store refund flows.

---

## 10. Geofence sanity checks

Two layers, because client-only is spoofable:

1. **Client-side** (already in `geofence_service.dart`): runs on Discover-tab open and at heartbeat to decide UX state (show venue picker, show "you're outside the radius" banner, etc.).
2. **Server-side** (new): every check-in and heartbeat is validated by the `checkInToVenue` and `heartbeat` Cloud Functions. The function reads `venues/{venueId}.lat/lng/radiusMeters`, computes Haversine distance to the reported position, and rejects writes outside the radius. Without this, a user can fake presence.

Recommended hardening for v1.1: tie presence to a venue-supplied **BLE beacon** or **Wi-Fi SSID** (proximity proof beyond GPS). Adds a hardware/install dependency at the venue but eliminates GPS spoofing.

---

## 11. Verification flow detail

Sequence:

1. Client uploads `id.jpg` to `gs://clubping/verifications/{uid}/id.jpg` and `selfie.jpg` to `.../selfie.jpg`. Storage rules: only the user can write to their own `verifications/{uid}/` path; no one (including the user) can read it once written.
2. Client calls `submitVerification` with the two storage paths. Function creates `verifications/{uid}` with `status: pending` and sets `users/{uid}.verificationSubmitted: true`. **Returns success immediately.**
3. The client UI now allows chat session creation (the gate is `verificationSubmitted == true`, not `verified == true`).
4. A moderator (internal admin web app, out of scope here — recommend a simple Firebase-Auth-protected Next.js console) reviews the photos and calls `reviewVerification`.
5. On approve: `users.verified = true`, push to user, blue checkmark appears.
6. On reject: `users.verified = false`, `users.verificationStatus = rejected`, push to user, chat-creation gate flips back to closed until they resubmit. (`verificationSubmitted` stays `true` for audit; UI uses `verificationStatus` to decide what to show.)

The current client treats only `verified == true` as the gate (`auth_service.dart`). The engineer needs to widen the gate to "submitted OR verified" per the rule above.

---

## 12. Gap analysis — mocked today vs. needed

This is the punch list.

| Subsystem | Today (mocked) | Needs to be |
|---|---|---|
| Discover profiles | `kMockProfiles` (30 hardcoded users in `models.dart`) | Live query against `venue_presence` + priority queue from `ping_requests` |
| Matches | `kMockMatches` | Created server-side by `swipeRight` on mutual |
| Chat messages | In-memory `_chatMessages: List<Message>` in `MainShell` | Subcollection of `chat_sessions`, deleted on session end |
| Venue list | `kMockVenues` (6 hardcoded venues in `models.dart`) | Read from `venues/` Firestore collection |
| Geofence | Single hardcoded GPS point + 100m radius in `GeofenceService` | Multi-venue, server-validated, with 10-minute leave-grace sweeper |
| Pings balance | Local int in `MainShell._pingCount` | `users/{uid}.pings`, mutated only by Cloud Functions |
| Ping refill | Client-side `Timer.periodic(6h)` | Server-side scheduled function |
| Phone signup | Anonymous Firebase Auth + phone stored in state (see `_sendPhoneOtp`) | Real Firebase Phone Auth with `verifyPhoneNumber` and SMS code |
| Block list | `BlockedUsersStore` (in-memory singleton, lost on app close) | `blocks/` collection; symmetric writes |
| Verification | `auth_service.dart` only checks `users.verified`; no upload UI for ID/selfie | New screen + Storage upload + `submitVerification` + admin review console |
| Push notifications | Not wired | FCM token registration + the 6 events in §8 |
| IAP | UI is in `ping_store_screen.dart` but no real purchase | StoreKit / Play Billing client integration + `validatePingPurchase` server verification |
| Chat session timer | Client-only `Timer.periodic(1s)` countdown in `MainShell` | Server-authoritative `endsAt`; client renders local countdown but server cuts off the session |
| Radar prompt | `_RadarPromptDialog` sets a local bool | Same UX, persisted to `users.showOnRadar`, respected by Discover queries |

---

## 13. Open questions for the product owner

These should be answered before the engineer locks in the schema.

- **OQ-1.** When a user leaves the venue past the 10-minute grace, are spent pings on still-pending ping requests refunded? Current spec says no. Confirm.
- **OQ-2.** Two users in the same venue who matched yesterday and are both back tonight — can they re-match? If yes, do we ignore the prior `match` doc? If no, do we display "You've matched before" somewhere?
- **OQ-3.** What's the chat retention policy in `archived_messages`? 30/60/90 days? Is there a user-initiated delete-my-data flow (GDPR/CCPA)?
- **OQ-4.** Who counts as a "moderator" — internal staff only, or venue partners too? Affects auth model for the review console.
- **OQ-5.** Should the recipient see *any* signal that they have unanswered incoming pings before opening Discover (a badge, a ping count)? Spec currently says no notification on incoming like; only on mutual match.
- **OQ-6.** Reporting flow specifics — does a report immediately end the session, immediately block the reported user, both, neither?
- **OQ-7.** Underage / fake-ID detection beyond manual review — do we want a third-party KYC vendor (Onfido, Persona, Stripe Identity) for v1, or pure manual?
- **OQ-8.** What's the maximum number of chat extensions per session? Unlimited so long as the user has pings? Cap at e.g. 3 (50-min total)?
- **OQ-9.** When `liveCount` shows for users outside the venue (per §3.9), is it real-time or rate-limited? Real-time may leak presence to people who shouldn't see it. Suggest 1-minute stale.
- **OQ-10.** Is there a per-venue minimum age (some clubs are 21+)? If yes, add `minAge` to `venues/`.

---

## 14. Recommended build order

1. **Firestore schema + security rules** (everything in §4 and §7).
2. **Auth lifecycle + verification submission** (§5.1, §5.2). Gets you a real user record with the right gates.
3. **Venues + check-in + presence sweeper** (§5.3). Without this, nothing else has scope.
4. **Pings ledger + signup grant + refill** (§5.4). Currency must exist before the swipe flow.
5. **`swipeRight` + `swipeLeft` + match creation + chat session creation** (§5.5).
6. **Chat messages + session timers + session end + archive** (§5.5).
7. **Push notifications** (§8).
8. **IAP server validation** (§9, §5.4).
9. **Reports + blocks + admin review console** (§5.6, §11).
10. **Background geofence push** (§8 last row, v1.1).

Each step should ship behind a Firebase Remote Config flag so we can test on a single venue with a small group before turning it on for everyone.

---

*End of spec.*
