# ClubPing CLAUDE.md — Full-Stack Rules (May 2026)

## Project Overview
ClubPing = "Tinder for the club, only works inside." Location-gated dating app with time-boxed chats, ping currency, verification gate, and auto-deleting messages. 90% frontend already built with neon dark design system. Backend is currently all mocks.

Primary sources of truth (never deviate):
- ClubPing_Build_Guide.docx (full-stack guide + screen specs + build order)
- ClubPing_Backend_Spec.docx (detailed product rules + Firestore model + Cloud Functions catalog)

## Strict Rules
- Follow Build Guide §23 build order exactly (Phase 1 = Firestore schema + security rules first).
- All trusted logic (pings, matches, chat sessions, geofence validation, IAP) MUST happen in Cloud Functions — never allow direct client writes.
- Use Riverpod 2.x exactly as described in Build Guide §9.3.
- Use go_router for navigation (§9.4).
- Follow the exact data model in Build Guide §11 and Backend Spec §4.
- Security rules must match Build Guide §13 sketch.
- Design system, colors, typography, widgets, and motion from Build Guide §8 must be respected.
- All Product Rules in Build Guide §4 and Backend Spec §3 are canonical.

## Tech Stack
- Frontend: Flutter (Dart 3.3+), Riverpod, go_router, firebase_* plugins
- Backend: Firebase (Auth + Firestore + Storage + Functions Node.js 20 + FCM)
- State: Riverpod providers (currentUserProvider, discoverQueueProvider, activeChatSessionProvider, etc.)
- Services layer: venue_service.dart, swipe_service.dart, chat_service.dart, ping_service.dart, etc. (never call Firestore directly from widgets)

## Workflow
- Always use Superpowers full planning mode first.
- Create detailed phased plan before writing code.
- Every change must be behind a Remote Config flag when possible.
- Use atomic transactions for pings/matches.
- Make swipeRight the most carefully tested function.

Never hallucinate product behavior. Always check both spec documents first.