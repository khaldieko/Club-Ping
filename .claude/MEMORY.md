# ClubPing Project Memory

## Project
- **App:** ClubPing — "Tinder for the club, only works inside"
- **Repo:** https://github.com/khaldieko/Club-Ping.git (user: khaldieko)
- **Stack:** Flutter (Dart 3.3+) + Firebase (Auth, Firestore, Storage, Functions, FCM)
- **Project ID:** clubping-19b4e

## Spec Sources of Truth
- BUILD_GUIDE.md — master spec (overrides BACKEND_SPEC if conflict)
- BACKEND_SPEC.md — backend detail (data model §4, Cloud Functions §5, security §7)

## Current State
- Frontend ~90% built, 15 screens, mock data throughout
- Firebase Auth partially wired for signup only
- Phase 1 COMPLETE: Firestore schema + security rules + indexes + new models

## Files Created in Phase 1
- firestore.rules — hardened security rules
- firestore.indexes.json — composite indexes
- storage.rules — Storage security rules
- firebase.json — updated with firestore + functions + storage sections
- pubspec.yaml — added flutter_riverpod, go_router, cloud_functions, firebase_app_check
- lib/models/app_user.dart — AppUser (users/{uid})
- lib/models/venue.dart — VenueModel
- lib/models/venue_presence.dart — VenuePresence
- lib/models/ping_request.dart — PingRequest
- lib/models/match_model.dart — MatchModel
- lib/models/chat_session.dart — ChatSession
- lib/models/chat_message.dart — ChatMessage
- lib/models/ping_transaction.dart — PingTransaction

## Next Phase
Phase 2: Auth lifecycle + verification (onUserCreate CF, submitVerification CF, update auth_service.dart, create verification_screen.dart)
