import 'package:club_ping/models/app_user.dart';
import 'package:club_ping/models/chat_message.dart';
import 'package:club_ping/models/chat_session.dart';
import 'package:club_ping/models/match_model.dart';
import 'package:club_ping/models/models.dart';
import 'package:club_ping/models/ping_request.dart';
import 'package:club_ping/services/swipe_service.dart';
import 'package:flutter_test/flutter_test.dart';

AppUser _user({
  bool submitted = false,
  VerificationStatus status = VerificationStatus.unsubmitted,
  DateTime? unlimitedUntil,
  int pings = 10,
}) {
  return AppUser(
    uid: 'me',
    displayName: 'Ada',
    age: 24,
    gender: 'Woman',
    verificationSubmitted: submitted,
    verificationStatus: status,
    unlimitedUntil: unlimitedUntil,
    pings: pings,
    verified: status == VerificationStatus.approved,
    currentVenueId: 'venue-1',
    activeChatSessionId: 'session-1',
  );
}

void main() {
  group('AppUser chat gate and ping pass', () {
    test('chat stays locked until verification is submitted', () {
      expect(_user().canChat, isFalse);
      expect(
        _user(submitted: true, status: VerificationStatus.pending).canChat,
        isTrue,
      );
      expect(
        _user(submitted: true, status: VerificationStatus.approved).canChat,
        isTrue,
      );
    });

    test('a rejected verification re-locks chat', () {
      expect(
        _user(submitted: true, status: VerificationStatus.rejected).canChat,
        isFalse,
      );
    });

    test('unlimited pass is active only while the expiry is in the future', () {
      expect(
        _user(unlimitedUntil: DateTime.now().add(const Duration(hours: 1)))
            .isUnlimited,
        isTrue,
      );
      expect(
        _user(unlimitedUntil: DateTime.now().subtract(const Duration(minutes: 1)))
            .isUnlimited,
        isFalse,
      );
      expect(_user().isUnlimited, isFalse);
    });

    test('profile updates cannot carry server-owned fields', () {
      final update = _user(pings: 42).toProfileUpdate();
      expect(update['displayName'], 'Ada');
      for (final key in [
        'pings',
        'verified',
        'verificationStatus',
        'verificationSubmitted',
        'currentVenueId',
        'currentVenueSessionId',
        'activeChatSessionId',
        'unlimitedUntil',
        'lastPingRefillAt',
      ]) {
        expect(update.containsKey(key), isFalse, reason: key);
      }
    });

    test('copyWith keeps currency and verification when the name changes', () {
      final next = _user(pings: 7).copyWith(displayName: 'Ava');
      expect(next.displayName, 'Ava');
      expect(next.uid, 'me');
      expect(next.pings, 7);
      expect(next.verified, isFalse);
    });
  });

  group('Profile card identity', () {
    test('identity line shows only the fields the person opted into', () {
      const hidden = Profile(
        id: '1',
        name: 'Zara',
        age: 26,
        location: '',
        bio: '',
        tags: [],
        photoUrl: '',
        distance: '',
        gender: 'Woman',
        showGender: false,
        orientation: 'Straight',
        showOrientation: false,
      );
      expect(hidden.identityLine, isEmpty);
      expect(hidden.initial, 'Z');

      const shown = Profile(
        id: '1',
        name: 'Zara',
        age: 26,
        location: '',
        bio: '',
        tags: [],
        photoUrl: '',
        distance: '',
        gender: 'Woman',
        showGender: true,
        orientation: 'Straight',
        showOrientation: true,
      );
      expect(shown.genderDisplay, 'Female');
      expect(shown.identityLine, 'Female, Straight');
    });

    test('a live user maps onto the discover card', () {
      final card = Profile.fromAppUser(
        _user(),
        distance: '12m away',
      );
      expect(card.id, 'me');
      expect(card.name, 'Ada');
      expect(card.age, 24);
      expect(card.distance, '12m away');
      expect(card.verified, isFalse);
    });

    test('unread count ignores the viewer and messages already read', () {
      final match = Match(
        id: 'm',
        profile: const Profile(
          id: 'them',
          name: 'Kai',
          age: 28,
          location: '',
          bio: '',
          tags: [],
          photoUrl: '',
          distance: '',
        ),
        matchedAt: DateTime.utc(2026, 1, 1),
        messages: [
          Message(
            id: '1',
            senderId: 'them',
            text: 'hey',
            timestamp: DateTime.utc(2026, 1, 1, 1),
          ),
          Message(
            id: '2',
            senderId: 'me',
            text: 'hi',
            timestamp: DateTime.utc(2026, 1, 1, 2),
          ),
          Message(
            id: '3',
            senderId: 'them',
            text: 'seen',
            timestamp: DateTime.utc(2026, 1, 1, 3),
            isRead: true,
          ),
        ],
      );
      expect(match.lastMessage?.text, 'seen');
      expect(match.unreadCount, 1);
    });
  });

  group('Chat sessions', () {
    ChatSession session({
      required ChatSessionState state,
      required DateTime endsAt,
    }) {
      return ChatSession(
        id: 's',
        matchId: 'm',
        userIds: const ['ada', 'kai'],
        venueId: 'venue',
        state: state,
        startedAt: endsAt.subtract(const Duration(minutes: 15)),
        endsAt: endsAt,
      );
    }

    test('a session whose clock ran out is not active even if state says active', () {
      final timedOut = session(
        state: ChatSessionState.active,
        endsAt: DateTime.now().subtract(const Duration(seconds: 5)),
      );
      expect(timedOut.isActive, isFalse);
      expect(timedOut.isEnded, isFalse);
      expect(timedOut.remaining, Duration.zero);
      expect(timedOut.warningZone, isTrue);
    });

    test('an ended session stays closed even if endsAt is still ahead', () {
      final ended = session(
        state: ChatSessionState.endedManual,
        endsAt: DateTime.now().add(const Duration(minutes: 10)),
      );
      expect(ended.isActive, isFalse);
      expect(ended.isEnded, isTrue);
    });

    test('the last two minutes are the warning zone', () {
      final soon = session(
        state: ChatSessionState.active,
        endsAt: DateTime.now().add(const Duration(seconds: 90)),
      );
      final later = session(
        state: ChatSessionState.active,
        endsAt: DateTime.now().add(const Duration(minutes: 5)),
      );
      expect(soon.isActive, isTrue);
      expect(soon.warningZone, isTrue);
      expect(later.warningZone, isFalse);
      expect(soon.otherUid('ada'), 'kai');

      final alone = ChatSession(
        id: 'solo',
        matchId: 'm',
        userIds: const ['ada'],
        venueId: 'venue',
        state: ChatSessionState.active,
        startedAt: DateTime.now(),
        endsAt: DateTime.now().add(const Duration(minutes: 5)),
      );
      expect(alone.otherUid('ada'), isEmpty);
    });
  });

  group('Pings, matches, and swipe results', () {
    test('a ping is expired only after expiresAt', () {
      final live = PingRequest(
        id: 'p',
        fromUid: 'ada',
        toUid: 'kai',
        venueId: 'v',
        venueSessionId: 's',
        status: PingRequestStatus.pending,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(hours: 6)),
      );
      final stale = PingRequest(
        id: 'p2',
        fromUid: 'ada',
        toUid: 'kai',
        venueId: 'v',
        venueSessionId: 's',
        status: PingRequestStatus.pending,
        createdAt: DateTime.now().subtract(const Duration(hours: 7)),
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      expect(live.isPending, isTrue);
      expect(live.isExpired, isFalse);
      expect(stale.isExpired, isTrue);
    });

    test('swipeRight parses a match payload and defaults missing flags', () {
      final matched = SwipeResult.fromMap({
        'matched': true,
        'sessionId': 'sess',
        'matchId': 'match',
        'requestId': 'req',
      });
      expect(matched.matched, isTrue);
      expect(matched.requiresVerification, isFalse);
      expect(matched.sessionId, 'sess');

      final verify = SwipeResult.fromMap({
        'matched': false,
        'requiresVerification': true,
      });
      expect(verify.matched, isFalse);
      expect(verify.requiresVerification, isTrue);
      expect(verify.sessionId, isNull);

      expect(SwipeResult.fromMap(const {}).matched, isFalse);
    });

    test('a match points at the other person', () {
      final match = MatchModel(
        id: 'm',
        userIds: const ['ada', 'kai'],
        userA: 'ada',
        userB: 'kai',
        venueId: 'v',
        createdAt: DateTime.utc(2026, 1, 1),
        chatSessionId: 's',
      );
      expect(match.otherUid('ada'), 'kai');
      expect(match.otherUid('kai'), 'ada');
    });

    test('chat messages know when they carry media and who has read them', () {
      final text = ChatMessage(
        id: '1',
        senderId: 'ada',
        text: 'hey',
        createdAt: DateTime.utc(2026, 1, 1),
        readBy: const ['ada'],
      );
      final photo = ChatMessage(
        id: '2',
        senderId: 'kai',
        text: '',
        mediaUrl: 'https://example.com/a.jpg',
        mediaType: MediaType.image,
        createdAt: DateTime.utc(2026, 1, 1, 1),
        readBy: const ['kai', 'ada'],
      );
      expect(text.hasMedia, isFalse);
      expect(text.isReadBy('ada'), isTrue);
      expect(text.isReadBy('kai'), isFalse);
      expect(photo.hasMedia, isTrue);
      expect(photo.isReadBy('ada'), isTrue);
    });
  });
}
