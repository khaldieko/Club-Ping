// ─────────────────────────────────────────────────────────────
//  CLUBPING — DATA MODELS
// ─────────────────────────────────────────────────────────────

// Personality tags shown on profile cards and in signup
const List<String> kPersonalityTags = [
  'Adventurous', 'Chill vibes', 'Flirty', 'Deep talker',
  'Party animal', 'Good listener', 'Spontaneous', 'Laid-back',
  'Ambitious', 'Creative', 'Funny', 'Mysterious', 'Outgoing',
  'Intellectual', 'Free spirit', 'Romantic', 'Sarcastic',
  'Passionate', 'Empathetic', 'Night owl', 'Music lover',
  'Foodie', 'Dancer', 'Introvert', 'Social butterfly',
];

// Gender options
const List<String> kGenders = [
  'Woman', 'Man', 'Non-binary',
  'Trans woman', 'Trans man', 'Prefer not to say',
];

// ── Profile model ──────────────────────────────────────────
class Profile {
  final String id;
  final String name;
  final int age;
  final String location;
  final String bio;
  final List<String> tags;
  final String photoUrl;
  final String distance;
  final bool isNew;

  const Profile({
    required this.id,
    required this.name,
    required this.age,
    required this.location,
    required this.bio,
    required this.tags,
    required this.photoUrl,
    required this.distance,
    this.isNew = false,
  });
}

// ── Message model ──────────────────────────────────────────
class Message {
  final String id;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final bool isRead;

  const Message({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
    this.isRead = false,
  });
}

// ── Match model ──────────────────────────────────────────
class Match {
  final String id;
  final Profile profile;
  final List<Message> messages;
  final DateTime matchedAt;

  const Match({
    required this.id,
    required this.profile,
    required this.messages,
    required this.matchedAt,
  });

  Message? get lastMessage =>
      messages.isEmpty ? null : messages.last;

  int get unreadCount =>
      messages.where((m) => m.senderId != 'me' && !m.isRead).length;
}

// ── Mock data ─────────────────────────────────────────────

final List<Profile> kMockProfiles = [
  const Profile(
    id: '1',
    name: 'Zara',
    age: 26,
    location: 'Near the bar',
    bio: 'Third espresso martini deep. Ask me about the terrace 🌙',
    tags: ['House music', 'Night owl', 'Deep talker'],
    photoUrl: 'https://images.unsplash.com/photo-1529626455594-4ff0802cfb7e?w=600&q=80',
    distance: '12m away',
    isNew: true,
  ),
  const Profile(
    id: '2',
    name: 'Kai',
    age: 28,
    location: 'Main floor',
    bio: 'Every Friday since opening. I know the best corners here 🎶',
    tags: ['Regulars', 'Techno', 'Laid-back'],
    photoUrl: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=600&q=80',
    distance: '5m away',
  ),
  const Profile(
    id: '3',
    name: 'Sasha',
    age: 24,
    location: 'Dance floor',
    bio: 'Berlin mode activated. Show me the afterparty ✨',
    tags: ['Dancer', 'Adventurous', 'Spontaneous'],
    photoUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=600&q=80',
    distance: '3m away',
    isNew: true,
  ),
  const Profile(
    id: '4',
    name: 'River',
    age: 30,
    location: 'Rooftop',
    bio: 'Whiskey sour on the rooftop. Come find me 🥃',
    tags: ['Chill vibes', 'Music lover', 'Romantic'],
    photoUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=600&q=80',
    distance: '20m away',
  ),
  const Profile(
    id: '5',
    name: 'Maya',
    age: 25,
    location: 'Entrance',
    bio: 'First time here — someone explain this place to me 👀',
    tags: ['Funny', 'Outgoing', 'Social butterfly'],
    photoUrl: 'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=600&q=80',
    distance: '8m away',
  ),
  const Profile(
    id: '6',
    name: 'Leo',
    age: 27,
    location: 'DJ booth area',
    bio: 'DJ peaks at 02:00. Trust the data 📊',
    tags: ['Techno', 'Ambitious', 'Night owl'],
    photoUrl: 'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=600&q=80',
    distance: '15m away',
  ),
];

List<Match> kMockMatches = [
  Match(
    id: 'm1',
    profile: kMockProfiles[0],
    matchedAt: DateTime.now().subtract(const Duration(minutes: 15)),
    messages: [
      Message(
        id: 'msg1',
        senderId: '1',
        text: 'Hey! I saw you at the bar earlier 👀',
        timestamp: DateTime.now().subtract(const Duration(minutes: 14)),
        isRead: true,
      ),
      Message(
        id: 'msg2',
        senderId: 'me',
        text: 'Ha! Small world — this place is packed tonight',
        timestamp: DateTime.now().subtract(const Duration(minutes: 12)),
        isRead: true,
      ),
      Message(
        id: 'msg3',
        senderId: '1',
        text: 'Right?! Are you heading to the rooftop after? 🌙',
        timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
        isRead: false,
      ),
    ],
  ),
  Match(
    id: 'm2',
    profile: kMockProfiles[2],
    matchedAt: DateTime.now().subtract(const Duration(minutes: 40)),
    messages: [
      Message(
        id: 'msg4',
        senderId: 'me',
        text: 'Love your energy on the dance floor!',
        timestamp: DateTime.now().subtract(const Duration(minutes: 38)),
        isRead: true,
      ),
      Message(
        id: 'msg5',
        senderId: '3',
        text: 'Thank you!! The DJ is killing it tonight 🔥',
        timestamp: DateTime.now().subtract(const Duration(minutes: 35)),
        isRead: true,
      ),
    ],
  ),
  Match(
    id: 'm3',
    profile: kMockProfiles[4],
    matchedAt: DateTime.now().subtract(const Duration(hours: 1)),
    messages: [],
  ),
];
