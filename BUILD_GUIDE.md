# ClubPing — Full-Stack Build Guide

**Version:** 1.0
**Last updated:** May 6, 2026
**Owner:** Diego Akinwole (Product)
**Audience:** Engineer(s) building the entire app (frontend + backend) from zero or continuing from the current Flutter scaffold

This is the master spec. It covers product, design, frontend architecture, backend architecture, ops, and rollout. If you only need the backend portion, see the companion document `BACKEND_SPEC.md`; it is the same canonical rules with less frontend detail. Where the two disagree, this document wins.

---

## Table of contents

1. Executive summary
2. Product vision and positioning
3. Target user and use cases
4. Canonical product rules
5. End-to-end user journey
6. Information architecture and sitemap
7. Screen specifications (15 screens)
8. Design system
9. Frontend architecture (Flutter)
10. Backend architecture
11. Firestore data model
12. Cloud Functions catalog
13. Security rules
14. Push notifications
15. Monetization and in-app purchases
16. Verification and moderation
17. Analytics and instrumentation
18. Testing strategy
19. Release and deployment
20. Performance and cost
21. Accessibility
22. Privacy and legal
23. Recommended build order
24. Open questions
25. Appendix A — Current codebase map
26. Appendix B — Glossary

---

## 1. Executive summary

ClubPing is a Flutter-based mobile dating app whose entire premise is co-location: **the app only works while you are physically inside a supported nightclub**. Within the venue, users discover one another, send "pings" (likes that cost a unit of in-app currency), and start time-boxed chat sessions when matches form. Each session lasts 20 minutes by default and can be extended in 10-minute increments at 1 ping per increment. Chat history is destroyed at session end, so every conversation is fresh and pressure for IRL meetups is high.

The current state of the codebase is roughly 90% of the **frontend** built and zero percent of the **backend** built. The Flutter app has 15 fully-styled screens running on hardcoded mock data. Firebase Auth is partially wired for signup; Firestore writes happen on signup completion only. Everything that should be in Firestore — venues, presence, swipes, matches, chat sessions, messages, ping balances, verifications, blocks — currently runs in memory and disappears on app close.

The goal of this document is to give one engineer (or a small team) everything needed to take the existing Flutter scaffold to a shippable v1 on both iOS and Android, on top of a real Firebase backend that enforces the product rules.

---

## 2. Product vision and positioning

### 2.1 The bet

Dating apps suffer from three failure modes: low intent ("I'll swipe in bed forever and never meet"), bad-faith use ("send a creepy DM and ghost"), and stale match graveyards ("100 matches, zero conversations"). ClubPing's bet is that **time + location collapse all three**. If you have to be physically inside a club to use the app, and your conversation has a hard 20-minute timer, every interaction is high-intent. There's no opportunity to ghost — you're in the same room and the clock is ticking.

### 2.2 Positioning vs. incumbents

| Player | Mechanism | Why we are different |
|---|---|---|
| Tinder / Hinge / Bumble | Distance-based, unlimited time | We force co-location and a deadline. |
| Happn | Crossing paths in the city | Our radius is per-venue (≤100m), our session is bounded. |
| The League / Raya | Curated supply | We curate by venue, not by person. |
| Friended / Yubo | Group/social-first | We are 1:1 by design. |

ClubPing is best understood as **"a flirty layer on top of a venue you're already inside"** — not a place to spend time at home.

### 2.3 Why now

- Phone-native venue tooling (Bluetooth beacons, GPS accuracy in dense areas) finally good enough for sub-100m reliability.
- Verified-ID frameworks (Onfido, Persona, Stripe Identity) standardize trust.
- Gen-Z aversion to dating fatigue and creep messaging.
- Venues themselves want a reason to keep users inside longer — they're potential B2B partners.

---

## 3. Target user and use cases

### 3.1 Primary persona — "Going Out Sam," 22–32

Lives in a city with nightlife. Goes out 1–4 times a month. Has matched on Tinder before, has met up maybe once or twice. Comfortable with phone-as-wingman behavior. Cares about safety, will not message someone unverified, will not let someone unverified message them.

### 3.2 Secondary persona — "Visiting Riley," 24–35

Out of town for a weekend. Wants to meet a local but doesn't know which bar to go to. Browses the venue dashboard list (with live counts) to pick the room that looks alive.

### 3.3 Use cases in scope for v1

- Match with someone in the same room and start chatting within 60 seconds.
- Extend a great chat by buying more time.
- Browse venue live counts from outside the venue to decide where to go.
- Be findable inside the venue without exposing identity outside it.
- Stop being discovered without uninstalling the app (radar toggle).
- Block, report, and have those actions actually do something on the server.

### 3.4 Out of scope for v1

- Group chats / 3+ way matches.
- Story posts / public photo feeds.
- Friend lists / followers / public profiles.
- Discovery outside a venue.
- Cross-venue matching ("she was at Onyx, I'm at Prism, let's chat").
- Web app.

---

## 4. Canonical product rules

This section is the single source of truth for product behavior. Anything in the current codebase that disagrees with this section is wrong and should be reconciled to match the section.

### 4.1 Discoverability

A user in the Discover tab sees other users who satisfy all of the following:

1. Currently checked-in to the same venue as the viewer.
2. Match the viewer's gender preference filter ("Show me Men / Women / Everyone").
3. Match the viewer's age range filter.
4. Have `showOnRadar = true`.
5. Are not currently in an active chat session.
6. Are not blocked by the viewer, and have not blocked the viewer.
7. The viewer has not already swiped on them this venue session, **except** users who right-swiped on the viewer (those are re-prioritized at the top of the queue — see 4.3).

Sexual orientation is **not** used as a filter. The viewer sees whomever they chose to see regardless of the other person's orientation. Orientation is a profile display field only.

### 4.2 Pings (in-app currency)

A ping is the only currency in the app. It is spent on two things:

- **Right-swipe** — 1 ping per like. Creates a `ping_request` that expires after 6 hours if the recipient does not respond.
- **Chat extension** — 1 ping for each 10-minute extension added to an active chat session.

Left-swipes (pass) are free. New users get 10 pings on signup. Balance auto-refills to 10 every 6 hours if the user is below 10. Additional pings are bought via the Ping Store.

### 4.3 Discover priority queue (the matching shortcut)

When User A right-swipes User B, User A's profile card is inserted at the **front of User B's Discover queue**. User B sees User A on their next card.

This is the central UX innovation. It cuts the median time-to-match from "swipe through 20 cards" to "look at the next card." If User B also right-swipes, the mutual match fires immediately and a chat session starts.

**Resume semantics.** While a user is in an active chat session, they are removed from everyone else's Discover queue (rule 4.1.5). Their own incoming-like queue continues to grow in the background. When their chat ends and they pick "stay on radar," their queue resumes from where it left off. New likes that arrived during the chat are appended in arrival order behind any unread likes that were already there.

**Worked example.** User A has 5 unanswered incoming pings (P1..P5) queued in order when they open Discover. User A right-swipes P1; mutual match; chat session begins. While the session runs, P6 right-swipes on User A. The session ends after 20 minutes. User A picks "stay on radar." User A's next Discover view is P2, P3, P4, P5, P6, then anyone else they have not seen, **excluding** any of P2..P6 who are themselves now in a chat, who toggled off radar, who left the venue, or whose 6-hour ping request expired during User A's session.

### 4.4 Chat session lifecycle

A chat session is the only context in which two users can message each other. Sessions are server-authoritative — the client renders a countdown but the server is the source of truth for `endsAt` and `state`.

| State | Trigger |
|---|---|
| `active` | Both users right-swiped (mutual). 20-minute countdown starts. |
| `extended` | Same as `active`, but `endsAt` has been moved out by ≥1 extension. Stored as `state = active` with `extensionsCount > 0`. |
| `ended_timeout` | Countdown hit zero. |
| `ended_manual` | Either user tapped End Session. |
| `ended_block` | Either user blocked the other. |

When a session ends, the user sees a **radar prompt** ("Stay discoverable to others in the venue?"). Yes keeps them in the pool; No takes them off radar (toggle persists; user can re-enable in Settings).

**Chat continuation outside the venue.** Once a session is active, the timer rules, not the geofence. If a user steps outside the venue while in chat, the chat keeps running. The user can still send messages and extend with pings. They cannot start a *new* session from outside the venue.

**Chat history.** Messages are stored on the server during the session for delivery and re-open across app sessions. The instant the session ends, all messages are deleted from the user-readable view. Neither user can read the chat after it ends. For moderation we copy the messages to a server-only `archived_messages` collection before deletion, retained per legal policy (recommend 90 days).

### 4.5 Geofencing and venue check-in

Supported venues live in Firestore (`venues/`). Each venue stores center lat/lng and radius (default 100m, configurable per venue). On Discover tab open the client shows a venue picker that lists only venues the device is currently inside.

Once the user selects a venue, the client posts a check-in. The server validates that the reported GPS position is inside the radius (do not trust client gating alone — that's how someone outside fakes presence). On success, the server creates a presence doc, increments the venue's `liveCount`, generates a `currentVenueSessionId` for the user, and starts accepting heartbeats every ~30 seconds.

**Leaving the venue.** When the client detects the user has been outside the radius for more than a brief grace (~60s of GPS readings outside, to absorb noise), it alerts the user and starts a **10-minute return timer**. During those 10 minutes:

- The user remains in the Discover pool.
- Their already-sent ping requests for this venue session are kept.
- An active chat session, if any, keeps running.

If the user returns within 10 minutes, the timer resets. If 10 minutes elapse, the **leave-venue cleanup** runs server-side: presence doc removed, user hidden from other Discover queues, all of the user's outgoing pending ping requests for this venue session cancelled (the spent pings are not refunded — see Open Question OQ-1). Active chat sessions continue until the timer expires.

### 4.6 Verification gate

To form any chat session, both users must be ID + selfie verified. Browsing, swiping, and sending ping requests are unrestricted before verification. The block fires at chat creation — if either user is unverified, the system blocks the chat from starting and routes that user through verification.

The verification flow is **one-time**. Once approved, the user has a blue checkmark and is permanently verified across the app's lifetime. Verification runs in three states: `unsubmitted`, `pending` (uploaded but not yet reviewed), `approved`. The crucial bit: **submitting verification immediately unlocks chat**. The user does not have to wait for mod review (target SLA 6 hours) to keep playing. If the eventual review is `rejected`, chat re-locks until they resubmit.

### 4.7 Profile and content rules

A user has exactly one photo, used both as the profile photo and the Discover-card photo. Minimum age is 18, enforced at signup and re-validated against the ID at verification. Profile fields: `displayName`, `age`, `gender`, `pronouns`, `bio`, `vibeTags` (up to 5 from `kPersonalityTags`), `photoUrl`, `showGender`, `orientation`, `showOrientation`, `interestedIn`, `ageRange`.

### 4.8 Venue dashboard counts

Each venue's `liveCount` (currently checked-in users) must be visible both to users **inside** the venue (top of Discover screen, in the venue picker) and to users **outside** the venue (so they can choose where to go). For privacy, the count is rounded and rate-limited (1-minute staleness recommended).

### 4.9 Push notifications

The user must receive a push on: (a) mutual match formed, (b) new chat message during active session, (c) 2 minutes remaining on active chat, (d) device entered the radius of a supported venue. Incoming ping requests are **silent** — recipients learn about them only by opening Discover or by the mutual match push.

---

## 5. End-to-end user journey

A new user, Sam, hears about ClubPing from a friend on Friday afternoon.

1. **Saturday 9pm.** Sam downloads the app. Splash → Login → "I'm new" → SignupFlow. Picks Apple Sign-In. Walks through name → age → photo → gender → interested-in → vibe tags. Lands on the success screen with 10 free pings.
2. **Saturday 11pm.** Sam arrives at VOID Nightclub. Opens ClubPing. Discover tab shows a venue picker; only VOID is in range. Sam taps VOID and gets dropped into the Discover deck.
3. **Saturday 11:01pm.** Sam swipes right on Zara. Costs 1 ping. Zara is now sitting on a `ping_request` from Sam.
4. **Saturday 11:03pm.** Zara opens Discover; the priority queue surfaces Sam's card first. Zara right-swipes back. Mutual match. Both phones push "It's a ping! 💜 20 minutes starting now." Both phones land on the chat screen with a countdown ticking from 20:00.
5. **Saturday 11:10pm.** Sam and Zara are vibing. The chat hits 2:00 left; push: "2 minutes left with Zara — tap to extend for 1 ping." Sam taps extend. Timer jumps to 12:00 left. Sam's ping balance drops by 1.
6. **Saturday 11:22pm.** Timer hits zero. Both phones show: "Session ended. Stay discoverable to others in the venue?" Sam picks Yes. Sam is back in the Discover pool. The chat history is deleted from both their views.
7. **Saturday 11:45pm.** Sam steps outside for air. The app pings him: "You've left VOID. You have 10 minutes to come back." He returns in 3 minutes; no action needed.
8. **Sunday 12:30am.** Sam tries to start a new chat with someone he just matched. The verification gate fires. Sam uploads ID + selfie. The gate unlocks immediately; the chat starts.
9. **Sunday 6am.** Sam is home. Mod team reviews and approves Sam's verification. Sam wakes up to "You're verified."
10. **Sunday 11pm.** Sam is out again. The venue-detected push fires when he enters Onyx. He opens the app and starts swiping.

This is the canonical user journey; build every flow to support it without friction.

---

## 6. Information architecture and sitemap

```
Splash
  ├── Terms (modal)
  ├── Privacy Policy (modal)
  └── (auth state branches)
        │
        ├── Unauthenticated → Login ─── New here? → SignupFlow → Success → Home
        │                              Forgot password / change method (v1.1)
        │
        └── Authenticated → Home
                              │
                              ├── Mode select (Vibes / Heat) [see OQ-11]
                              │
                              └── MainShell (bottom nav, 3 tabs)
                                    │
                                    ├── Tab 1: Discover
                                    │     ├── Venue picker (modal)
                                    │     ├── Profile card stack (swipeable)
                                    │     ├── Match overlay
                                    │     └── Ping Store (push, when out of pings)
                                    │
                                    ├── Tab 2: Pings (chat)
                                    │     ├── Empty state ("no active session")
                                    │     └── Active session
                                    │            ├── Chat thread
                                    │            ├── Extend confirm dialog
                                    │            └── End / Block / Report overflow
                                    │
                                    └── Tab 3: Profile
                                          ├── Edit profile (name/bio/tags/photo)
                                          ├── Settings (push)
                                          │     ├── Notifications prefs
                                          │     ├── Privacy prefs (radar, last seen)
                                          │     ├── Discovery prefs (age range, show me)
                                          │     ├── Blocked users (push)
                                          │     ├── Data & privacy (push)
                                          │     ├── Terms (push)
                                          │     ├── Privacy policy (push)
                                          │     └── Sign out
                                          └── Ping Store (push)

Background:
  ├── Geofence-in detection (closed-app push: "VENUE is poppin'")
  └── Verification approved/rejected (push)
```

---

## 7. Screen specifications

Each screen below specifies: purpose, content, interactions, edge cases, and backend dependencies.

### 7.1 Splash

**Purpose.** First impression, brand reveal, route to login or home.

**Content.** Animated club background (the only screen using the full animated scene; all other screens use a static dark gradient to save GPU). NeonCocktail logo centered. Bottom two buttons: "Get started" (→ signup), "I already have an account" (→ login). Tiny legal line at bottom linking to Terms and Privacy Policy.

**Interactions.** Logo fades and lifts into place over ~2s using the `_uiCtrl` animation already in `splash_screen.dart`. Buttons fade in at 50–100% of the controller.

**Edge cases.** If `FirebaseAuth.instance.currentUser` is non-null and that user has `setupComplete: true`, skip to Home. If `setupComplete` is false, route into `SignupFlow(skipToProfile: true)`.

### 7.2 Login

**Purpose.** Sign in existing users via Apple, Email, or Phone (Phone marked "soon" in current build).

**Content.** Three method cards stacked. Tapping one expands it inline. Apple is one tap. Email expands into email + password fields and a "Log in" button. Inline error states (wrong password, email not verified, etc.) appear as a red banner below the form.

**Backend deps.** `signInWithEmailAndPassword`, `signInWithApple`, `signInWithCredential`. After successful auth, fetch `users/{uid}` and check `setupComplete`. If false, route into `SignupFlow(skipToProfile: true)`. If true, route to Home.

**Edge cases.** Email user who hasn't verified their email → block sign-in with a "tap the link in your email" message and a resend button.

### 7.3 SignupFlow

**Purpose.** Convert a new visitor into a fully-set-up user.

**Steps (existing 13-step flow).** Phone → OTP → Email → Apple → Rules → Name → Birthday → Gender → Orientation → Interests (Show me) → Vibe tags → Photo → Success. Note: the engineer should consolidate this into a single state machine; the current code has two parallel implementations (`signup_screen.dart` and `signup_flow.dart`) — pick one and delete the other.

**Validation.** Age ≥ 18. Name non-empty. Photo present (camera or gallery). Vibe tags between 1 and 5.

**Backend deps.** `createUserWithEmailAndPassword`, `sendEmailVerification`, `verifyPhoneNumber`, `signInWithCredential` (Apple), `storage.putFile` for photo, `firestore.users/{uid}.set({...})` on completion.

**Edge cases.** Email already in use → offer "Log in instead." Apple cancel → no error, just return to method picker. Phone with wrong country code → friendly error. Photo upload failure → user is on success screen; retry in background.

### 7.4 Home (mode picker)

**Purpose.** After auth, pick a vibe mode for tonight (Vibes / Heat). **See OQ-11** — this may collapse with Discover in v1; for now treat it as a UI theme switch that affects colors only.

**Content.** Two large gradient cards: Vibes (purple), Heat (red). Pick one → MainShell with the corresponding mode passed through.

### 7.5 MainShell

**Purpose.** The persistent bottom-nav shell that holds Discover, Pings, and Profile tabs. Session state (active match, countdown, chat messages, ping balance, selected venue, radar toggle) lives here so it survives tab switches.

**Tabs.** Discover, Pings, Profile. Tab transitions are a 280ms horizontal slide.

**State.** All session state currently lives in `_MainShellState` in memory. In v1, mirror this to Firestore: subscribe to `users/{me}` for ping balance and active session id; subscribe to `chat_sessions/{activeChatSessionId}` for countdown; subscribe to `chat_sessions/{id}/messages` for the thread.

### 7.6 Discover

**Purpose.** Surface eligible profiles in priority order; let the user ping right (1 ping) or pass left (free).

**Content.**

- Top bar: NeonCocktail logo (left), venue chip (center, tap to change venue), ping balance pill (right).
- Card stack (uses `flutter_card_swiper`). Each card: photo, name + age, identity line (gender + orientation if `showGender`/`showOrientation` true), distance / location, bio, vibe tags.
- Bottom action row: Skip (red X), Ping (purple/pink, with cost indicator "1"), and a separator for the priority queue badge ("Liked you" pill when the next card is from the priority queue).
- Match overlay: when a mutual fires, animate the two photos colliding into a "It's a ping!" moment with a "Send message" button → goes to Pings tab with the session active.

**Backend deps.** Listener on `ping_requests where toUid == me and status == pending` for the priority queue. Listener on `venue_presence/{currentVenueId}/users` to populate the rest of the pool. `swipeRight` and `swipeLeft` callables. `users/{me}.pings` listener for balance.

**Edge cases.** Out of pings → modal with two options: wait for refill (countdown to next refill), buy more (→ Ping Store). Out of cards in this venue → empty state ("Come back later or try another venue"). User has no `currentVenueId` → show venue picker by default. User is outside any supported venue → show "Find a venue near you" with a list sorted by distance.

### 7.7 Pings (chat)

**Purpose.** Show the user their active chat session. There is only ever one at a time.

**Two states.**

- **Empty.** "No active session yet — go ping someone." Big CTA to Discover.
- **Active.** Top bar: avatar + name of match, animated countdown ring around the avatar (color shifts orange < 2:00 left), overflow menu (End, Block, Report). Message thread. Composer with text + camera + send. Inline 10-minute extend button when timer < 5:00.

**Backend deps.** Listener on `chat_sessions/{id}` for `state` + `endsAt`. Listener on `chat_sessions/{id}/messages` for messages. `extendChatSession`, `endChatSession`, `blockUser`, `reportUser` callables.

**Edge cases.** Session ended while screen was backgrounded → on resume, show the radar prompt and route to empty state. Recipient blocks the sender mid-message → composer disables, banner appears ("This conversation has ended"). Network drop → composer queues messages locally and flushes on reconnect.

### 7.8 Ping Store

**Purpose.** Sell in-app currency.

**Content.** Header with current balance. Three products:

- $2 — 10 pings.
- $10 — 60 pings (BEST VALUE badge).
- $15 — Unlimited 24h (TONIGHT SPECIAL badge).

**Backend deps.** Native iOS StoreKit / Android Play Billing for the purchase. `validatePingPurchase` callable for server-side receipt verification and balance crediting (idempotent on `receiptHash`).

**Edge cases.** Purchase succeeds on device but server validation fails → show toast "Hang tight, we're processing your purchase" and retry validation with exponential backoff. Receipt already redeemed (re-install scenario) → server returns success without double-crediting.

### 7.9 Profile

**Purpose.** Let the user view and edit their own profile, see their ping balance, see referrals, and reach Settings.

**Content.** Hero card: photo + name + age + verified checkmark. Identity line (gender + orientation if shown). Bio (editable, ≤200 chars). Vibe tags (editable, up to 5). Referral block: invite code + "X / 9 weekly pings earned via referrals" — **see OQ-12**. CTA to Ping Store. Settings button (gear icon top-right).

**Backend deps.** `users/{me}` listener; writes to `users/{me}` for editable fields, gated by security rules to the `PROFILE_EDITABLE` set.

### 7.10 Settings

**Purpose.** App-level prefs.

**Sections.**

- **Notifications.** Matches (default on), Messages (default on), Nearby venue detected (default off).
- **Privacy.** Show on radar (toggle), Show last seen (toggle).
- **Discovery.** Age range (slider 18–80, default 21–35), Show me (multi-select: Men / Women / Everyone).
- **Account.** Blocked users (push), Data & privacy (push), Terms (push), Privacy policy (push), Sign out.

**Backend deps.** Writes to `users/{me}` for prefs. Reads from `blocks/` for blocked list.

### 7.11 Blocked users

**Purpose.** Show all currently blocked users, let the user unblock.

**Content.** List of blocked profile rows. Each row: avatar, name, unblock button.

**Backend deps.** Query `blocks/` where blockerUid == me. `unblockUser` callable.

### 7.12 Data & privacy

**Purpose.** GDPR / CCPA-friendly controls — download my data, delete my account.

**Content.** Two CTAs. "Download my data" generates a JSON dump and emails it. "Delete my account" runs a soft delete (30-day cooldown), with a confirm flow that requires the user to type DELETE.

**Backend deps.** `requestDataExport` callable, `requestAccountDeletion` callable.

### 7.13 Privacy policy / 7.14 Terms

**Purpose.** Legal pages. Static markdown rendered with a back button.

### 7.15 Verification (new — not yet in current code)

**Purpose.** Collect government ID + selfie, submit for review, unlock chat immediately.

**Content.** Three sub-steps. (a) Camera capture of front of ID. (b) Camera capture of selfie. (c) Submit. On success: confetti + "You're cleared to chat. We'll send you a push when our team approves your blue checkmark." Edge: rejection state has a "Try again" CTA that returns to step (a).

**Backend deps.** Storage upload to `verifications/{uid}/`. `submitVerification` callable.

---

## 8. Design system

The app is dark-mode only. Light mode is out of scope for v1.

### 8.1 Color palette

| Token | Hex | Use |
|---|---|---|
| `bg` | `#0B0015` | Page background |
| `bg2` | `#110020` | Secondary surface, nav bar |
| `bg3` | `#18002E` | Tertiary surface |
| `card` | `#1B0B2E` | Card fills |
| `cardHigh` | `#240D3C` | Elevated card |
| `primary` | `#7B61FF` | Purple — brand, primary CTAs |
| `secondary` | `#FF3D81` | Pink — secondary accents |
| `accent` | `#00E5FF` | Cyan — highlights, glow |
| `t1` | `#F2EAFF` | Primary text |
| `t2` | `#BDA8D8` | Secondary text |
| `t3` | `#7A5F9A` | Muted text |
| `border` | `0x20C0A0FF` | Hairline border |
| `like` | `#00E676` | Right-swipe affirm |
| `nope` | `#FF3D57` | Left-swipe affirm |
| `gold` | `#FFD700` | Premium / rewards |

Brand gradient: `linear(7B61FF → BB44AA → FF3D81)` left-to-right. Used on hero CTAs and the splash logo.

### 8.2 Typography

Font: **Nunito** via `google_fonts`. Display weights 800/700/600, body 500/400. Numeric and code: **Courier New** (mono).

| Style | Size (sp) | Weight | Use |
|---|---|---|---|
| Display XL | 42 | 800 | Splash logo, headline moments |
| Display | 32 | 800 | Section heroes |
| Title | 22 | 700 | Card name + age |
| Body | 14 | 500 | Default body |
| Caption | 11 | 600 | Tags, microcopy, system labels |

### 8.3 Components

Re-use the prebuilt widgets in `lib/widgets/widgets.dart`. Highlights:

- `NeonCocktailIcon` — the logomark.
- `NeonLogo` — wordmark.
- `HolographicProfileCard` — Discover card.
- `PingButton`, `SkipButton`, `PrevButton` — Discover action row.
- `AnimatedClubBackground` — page bg (use `showFullScene: false` on every screen except Splash; full scene is GPU-expensive).
- `GlassmorphismCard` — translucent card.

### 8.4 Motion

- Tab transitions: 280ms ease-out-cubic horizontal slide.
- Swipe-card decisions: spring with mild rotation.
- Match overlay: 600ms collision animation, then 200ms scale-in for the CTA.
- Countdown ring: smooth color tween (purple → orange at <2:00).
- Haptics: `HapticFeedback.lightImpact` on swipe, `mediumImpact` on confirm, `heavyImpact` on purchase / match.

### 8.5 Iconography

Material rounded icons (`*_rounded` variants) throughout. Replace with the brand's custom icon set in v1.1.

---

## 9. Frontend architecture (Flutter)

### 9.1 Project layout (current)

```
lib/
  main.dart                    App root, MaterialApp, theme wiring
  firebase_options.dart        Generated by flutterfire configure
  models/
    models.dart                Profile, Match, Message, Venue, BlockedUsersStore, mocks
  screens/
    splash_screen.dart
    login_screen.dart
    signup_screen.dart         (consolidate with signup_flow.dart — see 7.3)
    signup_flow.dart
    home_screen.dart           Mode select + nested MainShell
    main_shell.dart            Bottom nav, session state holder
    discover_screen.dart
    ping_screen.dart           Chat
    ping_store_screen.dart
    profile_screen.dart
    settings_screen.dart
    blocked_users_screen.dart
    data_privacy_screen.dart
    terms_screen.dart
    privacy_policy_screen.dart
  services/
    auth_service.dart          ChangeNotifier; thin Firebase Auth wrapper
    geofence_service.dart      Hardcoded GPS check (needs to read venues/)
  theme/
    app_theme.dart             Color tokens, gradients, glows
    cp_theme.dart              Legacy CP palette (consolidate or delete)
  widgets/
    widgets.dart               All shared widgets (1000+ lines, consider splitting)
    toast_system.dart
    index.dart
  painters/
    club_painters.dart         Custom-painted scenes and effects
```

### 9.2 Recommended additions

```
lib/
  app.dart                     Pull ClubPingApp out of main.dart
  router/
    app_router.dart            Centralized go_router config
  services/
    venue_service.dart         Firestore venues + geofence + presence
    swipe_service.dart         swipeRight/swipeLeft callables, listeners
    chat_service.dart          Chat session + messages + extension
    ping_service.dart          Ping balance, IAP, ledger
    verification_service.dart  Submit ID/selfie, listen for review
    notification_service.dart  FCM token + handler
  state/
    app_state.dart             Provider/Riverpod root
    session_state.dart         Active chat session
    discover_state.dart        Queue, filters, venue
  models/
    profile.dart               Split models.dart per type
    message.dart
    venue.dart
    chat_session.dart
    ping_transaction.dart
```

### 9.3 State management

Current code uses a mix of `setState` and a single `ChangeNotifier` in `auth_service.dart`. For v1 I recommend **Riverpod 2.x** (`flutter_riverpod`) with the following providers:

- `currentUserProvider` — stream of `users/{me}` doc.
- `currentVenueProvider` — derived from `currentUser.currentVenueId`.
- `discoverQueueProvider` — combined stream of priority pings + venue roster.
- `activeChatSessionProvider` — stream of `chat_sessions/{activeChatSessionId}` or null.
- `chatMessagesProvider` — family by sessionId, stream of messages.
- `pingBalanceProvider` — derived from `currentUser.pings`.

Why Riverpod over Provider: better testability, no `BuildContext` coupling, supports `family` and `autoDispose` cleanly for per-session streams.

### 9.4 Routing

Replace ad-hoc `Navigator.push(MaterialPageRoute(...))` calls with **`go_router`**. Define every route under a single config, including deep links for push notifications (`clubping://chat/{id}`, `clubping://venue/{id}`, `clubping://verify`, `clubping://profile`). Deep links route through `onGenerateRoute` and require manifest entries on Android and `CFBundleURLTypes` on iOS.

### 9.5 Network and offline

- All Firestore reads/writes go through services in `lib/services/`. The widget layer never imports `cloud_firestore` directly. This makes mocking trivial in tests.
- Firestore offline persistence is on by default — leave it on. The chat composer queues messages locally; they flush automatically when the connection returns.
- Photo and ID uploads use `firebase_storage` with progress callbacks shown in the UI.

### 9.6 Error and loading patterns

- Every async screen has three render branches: loading (shimmer or spinner), error (with retry CTA), data.
- A shared `ToastSystem` (already present) renders short-lived feedback.
- Firebase exceptions go through `_authError` (already in `signup_flow.dart`) — extend to a single `friendlyError(e)` helper used everywhere.

---

## 10. Backend architecture

### 10.1 Platform

- **Firebase Authentication** for identity (Apple, Email, Phone).
- **Cloud Firestore** for all app state (see Section 11).
- **Firebase Storage** for photo, ID document, selfie.
- **Cloud Functions for Firebase** (Node.js 20 or Python 3.11) for trusted writes. Pick Node.js for ecosystem maturity around Firebase Admin SDK and IAP libraries.
- **Firebase Cloud Messaging** for push.
- **App Check** (DeviceCheck on iOS, Play Integrity on Android) to throttle bot/abuse traffic.

### 10.2 Diagram

```
                   ┌─────────────────────────────┐
                   │      Flutter client          │
                   │  (iOS, Android, future Web)  │
                   └────────┬────────────────────┘
                            │
            ┌───────────────┼────────────────┐
            ▼               ▼                ▼
   Firebase Auth    Cloud Firestore    Firebase Storage
            │               │                │
            │               ▼                │
            │     Firestore triggers          │
            │               │                │
            │               ▼                │
            └──────▶ Cloud Functions ◀───────┘
                            │
            ┌───────────────┼────────────────┐
            ▼               ▼                ▼
       FCM (push)   Apple/Google IAP    Admin console
                       receipts          (Next.js)
```

### 10.3 Why Cloud Functions (not a custom server)

- **Mutating Firestore from a trusted environment** without standing up a server.
- **Firestore triggers** are first-class — `onWrite` for derived state, no polling.
- **Scheduled functions** for sweeps (presence, ping expiry, session expiry).
- **Native callable functions** keep the client integration shape simple (`functions.httpsCallable('swipeRight').call(...)`).
- Costs scale to zero in dev.

### 10.4 Admin console (out of scope but required by v1)

A simple Next.js app behind Firebase Auth (admin custom claims) that gives the mod team three pages: (a) verification review queue with side-by-side ID + selfie + decision buttons, (b) reports queue, (c) ad-hoc user lookup with block/unblock and force-end-chat actions. Recommend hosting on Vercel or Firebase Hosting under `admin.clubping.app`. Custom domain optional.

---

## 11. Firestore data model

`{uid}` is the Firebase Auth UID. All timestamps are Firestore `Timestamp`. Read this section together with Section 13.

### 11.1 `users/{uid}`

| Field | Type | Notes |
|---|---|---|
| `uid` | string | Mirror for queries |
| `displayName` | string | First name only |
| `email` | string | Empty for phone-only |
| `phone` | string | Empty for email-only |
| `age` | int | ≥18 enforced |
| `dob` | timestamp | Filled at verification |
| `gender` | string | `Man` / `Woman` / `Beyond Binary` / `Prefer not to say` |
| `pronouns` | string | Default `they/them` |
| `orientation` | string | Display only — not a filter |
| `showGender` | bool | Display on Discover card |
| `showOrientation` | bool | Display on Discover card |
| `bio` | string | ≤200 chars |
| `vibeTags` | array<string> | ≤5 from `kPersonalityTags` |
| `photoUrl` | string | Storage public URL |
| `interestedIn` | string | `Men` / `Women` / `Everyone` |
| `ageRange` | map | `{min: int, max: int}` |
| `verified` | bool | Mod-approved |
| `verificationSubmitted` | bool | ID+selfie uploaded |
| `verificationStatus` | string | `unsubmitted` / `pending` / `approved` / `rejected` |
| `setupComplete` | bool | Finished signup |
| `pings` | int | Cache of ledger (Section 11.10) |
| `lastPingRefillAt` | timestamp | For 6h refill |
| `currentVenueId` | string\|null | Current check-in |
| `currentVenueSessionId` | string\|null | Per-checkin scope token |
| `showOnRadar` | bool | Discoverable in current venue session |
| `activeChatSessionId` | string\|null | Set while in chat |
| `fcmTokens` | array<string> | Per-device tokens |
| `referralCode` | string | The user's invite code |
| `referredBy` | string\|null | UID who invited them |
| `referralPingsThisWeek` | int | Weekly cap counter (see OQ-12) |
| `mode` | string | `vibes` / `heat` (UI theme; see OQ-11) |
| `createdAt` | timestamp | |
| `authMethod` | string | `apple` / `email` / `phone` |

### 11.2 `venues/{venueId}`

| Field | Type | Notes |
|---|---|---|
| `name` | string | Display |
| `neighborhood` | string | Display |
| `lat` | double | Center |
| `lng` | double | Center |
| `radiusMeters` | int | Default 100 |
| `liveCount` | int | Maintained by trigger |
| `active` | bool | Soft-disable |
| `timezone` | string | IANA |
| `minAge` | int | Per-venue minimum (see OQ-10) |
| `createdAt` | timestamp | |

### 11.3 `venue_presence/{venueId}/users/{uid}`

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

### 11.4 `ping_requests/{requestId}`

| Field | Type | Notes |
|---|---|---|
| `fromUid` | string | Sender |
| `toUid` | string | Recipient |
| `venueId` | string | |
| `venueSessionId` | string | Recipient's venue session for queue scoping |
| `status` | string | `pending` / `matched` / `passed` / `expired` / `cancelled` |
| `createdAt` | timestamp | |
| `expiresAt` | timestamp | `createdAt + 6h` |
| `respondedAt` | timestamp\|null | |

Composite indexes: `(toUid, status, createdAt asc)`, `(venueId, status, expiresAt asc)`, `(fromUid, status)`.

### 11.5 `matches/{matchId}`

| Field | Type |
|---|---|
| `userIds` | array<string> (sorted) |
| `userA` / `userB` | string |
| `venueId` | string |
| `createdAt` | timestamp |
| `chatSessionId` | string |

### 11.6 `chat_sessions/{sessionId}`

| Field | Type |
|---|---|
| `matchId` | string |
| `userIds` | array<string> (sorted) |
| `venueId` | string |
| `state` | `active` / `ended_timeout` / `ended_manual` / `ended_block` |
| `startedAt` | timestamp |
| `endsAt` | timestamp |
| `endedAt` | timestamp\|null |
| `extensionsCount` | int |
| `extendedBy` | array<string> |
| `warningSentAt` | timestamp\|null |

### 11.7 `chat_sessions/{sessionId}/messages/{messageId}`

| Field | Type |
|---|---|
| `senderId` | string |
| `text` | string |
| `mediaUrl` | string\|null |
| `mediaType` | `image` / `video` |
| `createdAt` | timestamp |
| `readBy` | array<string> |

### 11.8 `archived_messages/{sessionId}/messages/{messageId}`

Admin-only. Mirror written by the session-end trigger before user-visible messages are deleted.

### 11.9 `verifications/{uid}`

| Field | Type |
|---|---|
| `status` | `pending` / `approved` / `rejected` |
| `idDocPath` | string |
| `selfiePath` | string |
| `submittedAt` | timestamp |
| `reviewedAt` | timestamp\|null |
| `reviewerUid` | string\|null |
| `rejectionReason` | string\|null |

### 11.10 `ping_transactions/{txnId}`

Append-only ledger. `users.pings` is a denormalized cache; the ledger is the truth.

| Field | Type | Notes |
|---|---|---|
| `uid` | string | |
| `delta` | int | + credit, − debit |
| `reason` | string | `signup_grant` / `refill` / `swipe` / `extend_chat` / `purchase` / `refund` / `referral` |
| `refId` | string\|null | Related ping_request / chat_session / IAP receipt |
| `productId` | string\|null | IAP product |
| `platform` | string\|null | `ios` / `android` |
| `receiptHash` | string\|null | IAP idempotency key |
| `createdAt` | timestamp | |

Enforce uniqueness on `(uid, receiptHash)` for purchase rows.

### 11.11 `reports/{reportId}`

| Field | Type |
|---|---|
| `reporterUid` | string |
| `reportedUid` | string |
| `chatSessionId` | string\|null |
| `reason` | string |
| `description` | string |
| `createdAt` | timestamp |
| `state` | `open` / `actioned` / `dismissed` |
| `reviewerUid` | string\|null |

### 11.12 `blocks/{blockerUid_blockedUid}`

| Field | Type |
|---|---|
| `blockerUid` | string |
| `blockedUid` | string |
| `createdAt` | timestamp |

Symmetric writes: when A blocks B, write both `blocks/{A_B}` and `blocks/{B_A}` so the Discover filter is one cheap doc-exists check.

### 11.13 `referrals/{code}` (optional, see OQ-12)

Map from referral code → owning UID, for cheap lookup on signup.

---

## 12. Cloud Functions catalog

All callables, triggers, and schedules needed for v1.

### 12.1 Lifecycle

- **`onUserCreate`** (auth trigger). Initializes `users/{uid}` with defaults, writes `signup_grant` ledger row crediting 10 pings, generates `referralCode`.
- **`onUserDelete`** (auth trigger). Cascade delete: user doc, verifications, presence, cancel open ping_requests, force-end any active chat session, scrub user mention from matches user lookup.

### 12.2 Verification

- **`submitVerification`** (callable). Creates `verifications/{uid}` with status `pending`, sets `users.verificationSubmitted = true`. Returns immediately.
- **`reviewVerification`** (admin callable). Sets `users.verified` per decision. Pushes notification.

### 12.3 Venue presence and geofence

- **`checkInToVenue`** (callable). Server-validates GPS against venue radius. Creates presence doc, sets `currentVenueId`, generates `currentVenueSessionId`, returns session id.
- **`heartbeat`** (callable, ~30s cadence). Updates `lastSeenAt`, `lastLat`, `lastLng`. Sets / clears `outsideRadiusSince`.
- **`leaveVenue`** (callable). Manual leave. Removes presence, decrements `liveCount`, cancels outgoing pending ping_requests for the venue session.
- **`venuePresenceSweeper`** (scheduled, every 1m). For each presence doc with `outsideRadiusSince` older than 10 minutes, runs the same cleanup as `leaveVenue`. Pushes "you left the venue."
- **`onPresenceWrite`** (Firestore trigger). Maintains `venues/{venueId}.liveCount` as an atomic counter.

### 12.4 Pings (currency)

- **`grantPingRefill`** (scheduled, every 1h). For each user with `pings < 10` and `lastPingRefillAt > 6h ago`, top up to 10. Writes `refill` ledger.
- **`validatePingPurchase`** (callable). Verifies receipt with Apple/Google. Writes `purchase` ledger and increments `users.pings`. Idempotent on `receiptHash`.

### 12.5 Matching and chat

- **`swipeRight`** (callable). The most important function in the app. Pseudocode:

```text
function swipeRight(callerUid, targetUid, venueId):
  assert caller.currentVenueId == venueId        # server-side trust
  assert caller.pings >= 1
  assert no block between caller and target
  assert target in same venue session, showOnRadar == true

  transaction:
    deduct 1 ping from caller, write ledger row
    inbound = find ping_request(from=target, to=caller, status=pending)
    if inbound exists:
      mutualMatch(caller, target, venueId)
    else:
      create ping_request(from=caller, to=target,
                          venueSessionId=target.currentVenueSessionId,
                          status=pending, expiresAt=now+6h)
  push to recipient (only on mutual; silent on single ping)
```

- **`swipeLeft`** (callable). Free. Records a `passed` ping_request (or marks the existing inbound as passed) so the swiper does not see them again this venue session.
- **`extendChatSession`** (callable). Verifies session is `active`, debits 1 ping, adds 10 minutes to `endsAt`, writes `extend_chat` ledger.
- **`endChatSession`** (callable). Marks `state = ended_manual` (or `ended_block`). Triggers `onChatSessionEnd`.
- **`chatSessionExpirer`** (scheduled, every 1m). For each `chat_sessions` where `state == active` and `endsAt < now`, sets `state = ended_timeout`.
- **`chatSessionWarning`** (scheduled, every 1m). For each `chat_sessions` where `state == active` and `endsAt - now ∈ [110s, 130s]` and `warningSentAt == null`, pushes "2 minutes left" and sets `warningSentAt`.
- **`onChatSessionEnd`** (Firestore trigger). Copies all messages to `archived_messages/`, deletes user-visible messages, clears `users.activeChatSessionId` for both participants, pushes the radar prompt to each.

### 12.6 Moderation

- **`reportUser`** (callable). Creates `reports/` doc.
- **`blockUser`** (callable). Writes symmetric `blocks/` docs. Force-ends any chat between the two with `ended_block`.

### 12.7 Ping expiry sweeper

- **`pingRequestExpirer`** (scheduled, every 5m). Marks `ping_requests` with `status == pending` and `expiresAt < now` as `status = expired`.

### 12.8 Background geofence push (v1.1)

- **`detectVenueArrival`** (Cloud Function or vendor solution). When a user's background location crosses into a supported venue's radius, push a "VENUE is poppin'" notification. Requires `flutter_background_geolocation` or native geofencing on the client.

---

## 13. Security rules

```
match /users/{uid} {
  allow read: if request.auth != null;
  allow create: if false;                     // function only
  allow update: if request.auth.uid == uid
                && onlyEditingFields([
                     'displayName', 'bio', 'vibeTags', 'pronouns',
                     'gender', 'showGender', 'orientation', 'showOrientation',
                     'photoUrl', 'interestedIn', 'ageRange',
                     'showOnRadar', 'fcmTokens', 'mode'
                   ]);
}

match /venues/{vid}        { allow read: if request.auth != null;
                              allow write: if false; }
match /venue_presence/{vid}/users/{uid} { allow read: if request.auth != null;
                                           allow write: if false; }

match /ping_requests/{rid} {
  allow read: if request.auth != null
               && (resource.data.fromUid == request.auth.uid
                || resource.data.toUid   == request.auth.uid);
  allow write: if false;
}

match /matches/{mid} {
  allow read: if request.auth != null
               && request.auth.uid in resource.data.userIds;
  allow write: if false;
}

match /chat_sessions/{sid} {
  allow read: if request.auth != null
               && request.auth.uid in resource.data.userIds
               && resource.data.state == 'active';
  allow write: if false;
}

match /chat_sessions/{sid}/messages/{mid} {
  allow read: if /* same as parent */;
  allow create: if request.auth.uid == request.resource.data.senderId
               && parentSession(sid).state == 'active';
  allow update, delete: if false;
}

match /archived_messages/{sid}/{mid} { allow read,write: if false; }   // admin SDK only
match /verifications/{uid}  { allow read: if request.auth.uid == uid;
                              allow write: if false; }
match /ping_transactions/{txn} { allow read: if request.auth.uid == resource.data.uid;
                                  allow write: if false; }
match /reports/{rid} { allow create: if request.auth.uid == request.resource.data.reporterUid;
                       allow read, update: if false; }
match /blocks/{id}   { allow read: if request.auth.uid in [resource.data.blockerUid,
                                                            resource.data.blockedUid];
                       allow write: if false; }
```

A `onlyEditingFields` rule helper is straightforward — compare `request.resource.data.diff(resource.data).affectedKeys()` to a `hasOnly(...)` allow-list.

---

## 14. Push notifications

| Event | Title | Body | Deep link |
|---|---|---|---|
| Mutual match | "It's a ping!" | "{name} matched with you. 20 minutes starting now." | `clubping://chat/{sessionId}` |
| New message | "{name}" | "{preview ≤80 chars}" | `clubping://chat/{sessionId}` |
| Session expiring | "2 minutes left with {name}" | "Tap to extend for 1 ping." | `clubping://chat/{sessionId}` |
| Verification approved | "You're verified" | "Tap to start chatting." | `clubping://profile` |
| Verification rejected | "Verification needs a redo" | "{rejectionReason}" | `clubping://verify` |
| Venue detected (v1.1) | "{venueName} is poppin'" | "{liveCount} people inside. Open ClubPing." | `clubping://venue/{venueId}` |
| Left venue | "You've left {venueName}" | "You have 10 minutes to come back." | `clubping://discover` |

Tokens live in `users.fcmTokens` as an array (multi-device). On token refresh, upsert; on logout, remove the current device token.

Quiet hours and rate limits should be applied to the venue-detected push so we do not push five times if the user enters and exits the radius.

---

## 15. Monetization and in-app purchases

### 15.1 Products

| SKU | iOS productId | Android productId | Price | What it does |
|---|---|---|---|---|
| `pings_10` | `com.clubping.pings.10` | `pings_10` | $1.99 | +10 pings |
| `pings_60` | `com.clubping.pings.60` | `pings_60` | $9.99 | +60 pings (BEST VALUE) |
| `unlimited_24h` | `com.clubping.unlimited.24h` | `unlimited_24h` | $14.99 | Unlimited swipes/extensions for 24h |

### 15.2 Flow

Client: `in_app_purchase` Flutter plugin → platform purchase → receipt → call `validatePingPurchase`. Server: verify with Apple's App Store Server API or Google's Play Developer API → write `ping_transactions` row with `receiptHash` for idempotency → atomically increment `users.pings` (or set `unlimitedUntil` timestamp for the 24h SKU).

### 15.3 Refunds

Direct users to App Store / Play Store refund channels for v1. When Apple notifies us of a refund (via App Store Server Notifications v2 webhook), the function writes a compensating `refund` ledger row and decrements the balance.

### 15.4 Revenue projections (rough)

Assume 1,000 nightly active users per supported venue at v1. If 5% convert at $9.99 ARPPU = ~$500/night/venue gross. Apple/Google take 30% in year 1 (15% if you can get the Small Business Program). Net ~$300–425/night/venue.

---

## 16. Verification and moderation

### 16.1 Verification flow

The Verification screen (Section 7.15) collects the ID + selfie. Storage rules: only the user can write to `verifications/{uid}/`; nobody (not even the user) can read once written. `submitVerification` creates the `verifications/{uid}` doc and flips `users.verificationSubmitted = true`. **The chat gate immediately opens at submission**, not at approval.

Recommended: integrate a KYC vendor (Onfido, Persona, or Stripe Identity) for automated liveness + ID OCR, with manual fallback only for low-confidence cases. Decision in §24 OQ-7.

### 16.2 Moderation

Moderators are internal staff. They sign into an admin Next.js console using Firebase Auth + a custom claim (`role: 'moderator'` or `'admin'`). The console offers three queues: verification review, reports, ad-hoc lookup with block / force-end-chat / suspend-account actions.

Suspension: a top-level `users/{uid}.suspended = true` field that the security rules and Cloud Functions check before allowing any swipe / chat / check-in. Suspensions can be temporary (with `suspendedUntil` timestamp) or permanent.

### 16.3 Reporting

Reporting flow surfaces from the chat screen overflow menu and from each profile card. Categories: `harassment`, `inappropriate_content`, `underage`, `spam`, `safety`, `other`. Creates a `reports/` doc. The Cloud Function attached to `onReportCreate` checks the chat session referenced and, if there's an active session, considers force-ending it (see OQ-6).

---

## 17. Analytics and instrumentation

Use Firebase Analytics for product analytics, **plus** event forwarding to Mixpanel or Amplitude for funnel/cohort analysis. Recommended events:

| Event | When | Key params |
|---|---|---|
| `signup_started` | User picks an auth method | `method` |
| `signup_completed` | `setupComplete` flips true | `method`, `durationSeconds` |
| `verification_submitted` | `submitVerification` succeeded | |
| `verification_approved` | mod approval | `secondsToApproval` |
| `venue_checked_in` | `checkInToVenue` returned | `venueId` |
| `venue_left` | leave-venue cleanup ran | `venueId`, `wasManual` |
| `swipe_right` | client invoked `swipeRight` | `venueId`, `wasInbound` (priority queue?) |
| `swipe_left` | | |
| `match_created` | server detected mutual | `venueId` |
| `chat_message_sent` | message created | `sessionId` |
| `chat_extended` | `extendChatSession` succeeded | `sessionId`, `extensionCount` |
| `chat_ended` | `onChatSessionEnd` fired | `sessionId`, `endReason`, `durationSeconds` |
| `ping_purchase` | `validatePingPurchase` succeeded | `productId`, `priceUsd` |
| `radar_toggled` | user flipped Show on radar | `nowOn` |
| `block_created` | `blockUser` succeeded | |
| `report_filed` | `reportUser` succeeded | `reason` |

North-star metric: **% of nightly active users who form at least one mutual match.** Target ≥30% by week 8.

---

## 18. Testing strategy

### 18.1 Unit tests (Dart)

- Models: serialization / deserialization round-trips, especially the timestamp handling.
- Services: mock Firestore via `fake_cloud_firestore` and Cloud Functions via injected interfaces. Test the swipe ordering algorithm in isolation.

### 18.2 Widget tests (Dart)

- Discover swipe gesture: setup with 3 mock profiles, simulate right-swipe, assert callback fired with correct profile.
- Chat composer: type, send, optimistic render, server confirm, error retry.
- Verification gate: with `verified = false` and `verificationSubmitted = false`, tapping a mutual match opens the verification screen; with `verificationSubmitted = true`, it opens chat directly.

### 18.3 Integration tests (Dart + Firebase Emulator)

- Run the Firestore + Auth + Functions emulator suite. Spin up two test users. Have them swipe right on each other. Assert: match doc, chat session doc, both users' `activeChatSessionId` populated, push notifications enqueued.
- 10-minute leave-venue grace: check in, simulate GPS outside, fast-forward time, assert cleanup ran.

### 18.4 Cloud Function tests (Node.js)

- Each callable function gets a Jest test that calls the function with simulated `context.auth` and asserts on Firestore state via the emulator.

### 18.5 Manual / pre-release checklist

- Sign in fresh on a clean device with each auth method.
- Run the canonical journey from Section 5 end to end.
- Test on iPhone SE (small screen), iPhone 15 Pro, Pixel 7 (notch), Samsung Galaxy S24 (curve).
- Background the app during an active chat, kill it, reopen — chat should resume.
- Airplane mode mid-conversation — typed message should queue and flush.

---

## 19. Release and deployment

### 19.1 Environments

- **dev** — Firebase project `clubping-dev`. Used by engineering. All functions deployable from any branch.
- **staging** — Firebase project `clubping-staging`. Closed beta, ~50 users. TestFlight + Play internal track.
- **prod** — Firebase project `clubping-prod`. App Store + Play Store production.

### 19.2 CI/CD

GitHub Actions:

- On PR: `flutter analyze`, `flutter test`, `firebase emulators:exec 'npm test'` (in `/functions`).
- On merge to `main`: build a release Android bundle and iOS archive, ship to internal tracks.
- On a tagged release: promote internal builds to staging, then manually to prod.

### 19.3 Feature flags

Use Firebase Remote Config for kill-switches: `feature_chat_enabled`, `feature_iap_enabled`, `feature_verification_required_for_chat`, `feature_unlimited_24h_sku`. Each section of the build order in §23 ships behind one of these.

### 19.4 Store submission gotchas

- **iOS App Review** is strict about location-required apps. The reviewer will be remote; the geofence must allow a documented "demo venue" toggle (`venues/demo` at the reviewer's coordinates, optionally enabled via a build flag) so they can complete review.
- **Sign In with Apple** is mandatory for any app offering third-party auth. We already use it.
- **Age rating**: 17+ on App Store, Mature 17+ on Play Store.
- **In-app purchases** must be Apple/Google IAP only — no Stripe / external checkout.

---

## 20. Performance and cost

### 20.1 Frontend perf budget

- App cold start to interactive: < 2.5s on a 3-year-old Android.
- Discover card swipe: 60fps on Pixel 5 and later.
- Battery during 30-minute chat: < 3% device battery (mostly from screen).

Hotspots to watch: `AnimatedClubBackground(showFullScene: true)` is a GPU burner — use it only on Splash. The Discover card stack uses a chromatic-aberration painter on drag; cap the particle count when device pixel ratio is high.

### 20.2 Firestore cost model

Most expensive ops:

- Listening to the discover queue (priority + roster) — keep page sizes ≤25 docs.
- Heartbeat writes — 30s × number of active users in a venue. At 1,000 users that's 33 writes/sec sustained. Use batched writes if a single user shares a function with others.

Budget at 10,000 DAU and median 1 hour/session: ~500k reads/day, ~250k writes/day, ~10 GB stored. Firestore cost ~$40/day at that scale. Functions invocations ~50k/day; well within the free tier for most months.

### 20.3 Storage cost

Photos: ~500 KB average × 10,000 users = 5 GB. Verification artifacts: ~1 MB × 10,000 = 10 GB. Cheap.

---

## 21. Accessibility

- Minimum touch target: 44×44 pt iOS, 48×48 dp Android.
- Color contrast: aim for WCAG AA on body text against `bg`. The pink `secondary` on dark bg passes; check small captions in `t3` and bump if needed.
- Dynamic Type: ensure all `GoogleFonts.nunito(...)` calls honor `MediaQuery.textScaleFactor`.
- Screen reader: every icon-only button needs a semantic label. The swipe deck is hard to screen-read — provide an alt list view (per OQ-13).
- Reduce Motion: when `MediaQueryData.disableAnimations == true`, swap `AnimatedClubBackground` for the static background and disable the match-overlay collision animation.

---

## 22. Privacy and legal

### 22.1 Data we collect

Phone, email, name, age, gender, orientation, pronouns, photo, ID document, selfie, GPS location, device tokens, transaction history.

### 22.2 Data we don't collect

Contacts, calendar, microphone, full photo library (only the picked image), call logs.

### 22.3 Required disclosures

- **App Store Privacy Nutrition Label**: covered above.
- **Google Play Data Safety**: same.
- **GDPR / CCPA**: provide data export + delete via the Data & Privacy screen (Section 7.12). Account-delete is a 30-day soft delete with a hard purge after.
- **ID and selfie**: retain only as long as needed for moderation; recommend 30 days after approval, then permanently delete the source files (the `verified: true` flag stays).

### 22.4 Age gate

Signup blocks age < 18. Verification re-validates against the ID. Underage discovered post-signup → suspend immediately, escalate.

### 22.5 Terms of service

Cover: arbitration, account termination rights, content ownership, photo/ID licensing, prohibited conduct, sexual content policy, no minors, no commercial use. Get this drafted by a lawyer before launch — the current `terms_screen.dart` is placeholder.

---

## 23. Recommended build order

Each step is a 1–2 week sprint for a solo full-stack engineer. Each is behind a Remote Config flag so it can ship to staging without affecting prod.

1. **Firestore schema + security rules.** Skeleton from Section 11 and 13. Seed `venues/` with two test venues.
2. **Auth lifecycle.** Wire `onUserCreate` and `onUserDelete`. Reconcile the two signup screens.
3. **Venue check-in + presence + sweeper.** Geofence becomes real. Live count appears on Discover.
4. **Pings ledger + signup grant + scheduled refill.** Currency exists.
5. **Verification submission + admin review console (minimal).** Photos upload, chat gate unlocks at submission.
6. **`swipeRight` + `swipeLeft` + match creation + chat session creation.** First real mutual match end-to-end.
7. **Chat messages + session timer + extensions + session end + archive.** Full chat loop.
8. **Push notifications.** Match / message / session-warning / verification-decision.
9. **IAP server validation.** Real money in.
10. **Reports + blocks.** Safety.
11. **Background geofence push.** v1.1.
12. **Analytics + dashboards.** Track north-star.

### Estimated calendar time

- Solo full-stack: 12–14 weeks to v1 (staging-ready), +2 weeks to App Store / Play Store live.
- Two engineers (1 frontend + 1 backend): 8 weeks.

---

## 24. Open questions

These need product decisions before code is locked in.

- **OQ-1.** When a user leaves the venue past the 10-minute grace, are spent pings on still-pending ping requests refunded? Current spec says no.
- **OQ-2.** Re-matching two users who matched on a prior night — allowed? If yes, do we surface a "matched before" badge?
- **OQ-3.** `archived_messages` retention — 30 / 60 / 90 days? Tied to legal advice.
- **OQ-4.** Who are moderators in v1 — internal staff only, or venue partners?
- **OQ-5.** Should the recipient see a count of unanswered incoming pings (a badge) before opening Discover? Currently no notification on incoming likes.
- **OQ-6.** Report flow effects — does filing a report immediately end the session, block the reportee, both, or neither?
- **OQ-7.** Use a KYC vendor (Onfido / Persona / Stripe Identity) or pure manual review for v1?
- **OQ-8.** Cap chat extensions per session? Spec is unlimited so long as user has pings.
- **OQ-9.** Outside-venue `liveCount` — real-time or rate-limited? Recommend 1-minute stale to reduce surveillance risk.
- **OQ-10.** Per-venue `minAge` (some clubs are 21+)? Field is in the schema; flow needs decision.
- **OQ-11.** Vibes vs. Heat mode on Home screen — is this just a color theme, or do the two modes have different rules? Current code only swaps colors.
- **OQ-12.** Referral system — what's the reward? Code in `profile_screen.dart` shows "X / 9 weekly pings earned via referrals" but no enforcement. Pings per signup? Per match? Weekly cap?
- **OQ-13.** Accessibility — does the swipe deck need an alternate list-view mode for screen reader users?
- **OQ-14.** Group photo policy — currently single photo. Will we ever allow a carousel?
- **OQ-15.** International — what's the country-launch plan? Affects KYC vendor choice and SMS pricing.

---

## 25. Appendix A — Current codebase map

### What's already built

- All 15 screens with final-looking neon dark design.
- Theme tokens, custom painters, animated club background.
- A wide library of reusable widgets (`widgets/widgets.dart`).
- Firebase Core, Auth, Firestore, Storage initialized.
- Apple Sign-In nonce/cryptosig wiring.
- Email signup with `sendEmailVerification`.
- Profile photo upload to Storage on signup success.
- Single-venue hardcoded geofence (`geofence_service.dart`).
- The swipe-card UX via `flutter_card_swiper`.
- The 20-minute chat countdown timer (client-side only).
- Ping store UI with confirm dialog (no real IAP yet).
- Settings prefs UI (local state, not persisted).
- Blocked users list (in-memory singleton, lost on app close).

### What's mocked or fake

- Discover profiles → `kMockProfiles` (30 hardcoded users in `models/models.dart`).
- Matches → `kMockMatches`.
- Chat messages → `_chatMessages: List<Message>` in `MainShell`.
- Venue list → `kMockVenues` (6 hardcoded venues).
- Phone signup → Anonymous Firebase Auth with phone string stored in state (not real Phone Auth).
- Pings balance → `MainShell._pingCount` (in-memory int).
- Ping refill → Client-side `Timer.periodic(6h)` (lost on app close).
- Block list → `BlockedUsersStore` (in-memory singleton).
- Verification gate → only checks `users.verified`; no upload UI.
- Push notifications → none.
- IAP → button taps just bump an in-memory int.
- Chat session timer → client-only countdown; nothing stops a user from extending forever for free if they edit the client.

### Recommended cleanups during the build-out

- Delete or merge `signup_screen.dart` and `signup_flow.dart` (two parallel implementations).
- Delete or merge `theme/cp_theme.dart` (legacy palette overlapping with `app_theme.dart`).
- Split `widgets/widgets.dart` into one widget per file under `widgets/`.
- Pull `ClubPingApp` from `main.dart` into `app.dart`.
- Move the chat session and discover-queue state out of `MainShell` and into Riverpod providers.
- Delete `lib/screens/App.js` (a stray file from elsewhere).
- Remove the `ErrorWidget.builder = ... SizedBox.shrink()` in `main.dart` for staging/prod — it hides real bugs.

---

## 26. Appendix B — Glossary

- **Ping** — In-app currency. 1 ping = 1 right-swipe or 1 ten-minute chat extension.
- **Ping request** — A right-swipe that has not yet been responded to. Lives ≤6 hours.
- **Mutual match** — Both users' ping_requests resolve to `matched`. Triggers a chat session.
- **Chat session** — A 20-minute (extendable) bounded conversation between two matched users. The only context in which they can message each other.
- **Radar** — The user's discoverability switch. Off ⇒ not visible to others in Discover; can still browse, send pings, and chat.
- **Venue session** — A scoping token generated at each check-in. Used to scope which ping requests "belong to tonight" so leaving the venue and coming back resets state cleanly.
- **Verification gate** — The rule that blocks chat-session creation until both users have submitted (not necessarily approved) ID + selfie.
- **Discover priority queue** — The slice of Discover surfaced to a user that contains profiles of people who already right-swiped on them.
- **Geofence-out grace** — The 10-minute window during which a user who stepped outside the venue can return without losing their state.

---

*End of guide.*
