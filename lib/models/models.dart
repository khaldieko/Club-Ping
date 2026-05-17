
import 'app_user.dart';

// ─────────────────────────────────────────────────────────
//  CLUBPING v3.2 — MODELS
// ─────────────────────────────────────────────────────────
const List<String> kPersonalityTags = [
  'Adventurous','Chill vibes','Flirty','Deep talker','Party animal',
  'Good listener','Spontaneous','Laid-back','Creative','Funny',
  'Mysterious','Outgoing','Night owl','Music lover','Dancer',
  'Intellectual','Romantic','Free spirit','Passionate','Social butterfly',
];
const List<String> kGenders = [
  'Woman','Man','Non-binary','Trans woman','Trans man','Prefer not to say',
];

class Profile {
  final String id, name, location, bio, photoUrl, distance, pronouns;
  final int age;
  final List<String> tags;
  final bool isNew;

  // Gender & orientation — set during signup, displayed only when user opts in
  final String gender;       // 'Man' | 'Woman' | 'Beyond Binary' | ''
  final bool showGender;
  final String orientation;  // e.g. 'Straight', 'Gay', 'Bisexual', ...
  final bool showOrientation;

  const Profile({
    required this.id, required this.name, required this.age,
    required this.location, required this.bio, required this.tags,
    required this.photoUrl, required this.distance,
    this.pronouns = 'they/them',
    this.isNew = false,
    this.gender = '',
    this.showGender = false,
    this.orientation = '',
    this.showOrientation = false,
  });

  String get initial => name.isNotEmpty ? name[0] : '?';

  /// Build a [Profile] from a live [AppUser] Firestore doc.
  factory Profile.fromAppUser(AppUser user, {String distance = ''}) {
    return Profile(
      id:              user.uid,
      name:            user.displayName,
      age:             user.age,
      location:        '',
      bio:             user.bio,
      tags:            user.vibeTags,
      photoUrl:        user.photoUrl,
      distance:        distance,
      pronouns:        user.pronouns,
      gender:          user.gender,
      showGender:      user.showGender,
      orientation:     user.orientation,
      showOrientation: user.showOrientation,
    );
  }

  /// Human-readable gender label shown on the card.
  String get genderDisplay {
    switch (gender) {
      case 'Man':           return 'Male';
      case 'Woman':         return 'Female';
      case 'Beyond Binary': return 'Beyond Binary';
      default:              return gender;
    }
  }

  /// Combined identity line shown under name/age on the Discover card.
  /// Only includes what the user has chosen to display.
  String get identityLine {
    final parts = <String>[];
    if (showGender && gender.isNotEmpty) parts.add(genderDisplay);
    if (showOrientation && orientation.isNotEmpty) parts.add(orientation);
    return parts.join(', ');
  }
}

enum MessageMediaType { image, video }

class Message {
  final String id, senderId, text;
  final DateTime timestamp;
  final bool isRead;
  final String? mediaPath;
  final MessageMediaType? mediaType;

  const Message({
    required this.id, required this.senderId, required this.text,
    required this.timestamp, this.isRead = false,
    this.mediaPath, this.mediaType,
  });

  bool get hasMedia => mediaPath != null && mediaPath!.isNotEmpty;
}

class Match {
  final String id;
  final Profile profile;
  final List<Message> messages;
  final DateTime matchedAt;
  Match({required this.id, required this.profile,
      required this.messages, required this.matchedAt});
  Message? get lastMessage => messages.isEmpty ? null : messages.last;
  int get unreadCount =>
      messages.where((m) => m.senderId != 'me' && !m.isRead).length;
}

// ─────────────────────────────────────────────────────────
//  VENUE
// ─────────────────────────────────────────────────────────
class Venue {
  final String id, name, neighborhood;
  final int liveCount;
  const Venue({
    required this.id,
    required this.name,
    required this.neighborhood,
    required this.liveCount,
  });
}

const List<Venue> kMockVenues = [
  Venue(id: 'void',   name: 'VOID Nightclub', neighborhood: 'Downtown',       liveCount: 312),
  Venue(id: 'xo',     name: 'XO Lounge',      neighborhood: 'Midtown',         liveCount: 187),
  Venue(id: 'prism',  name: 'Prism',           neighborhood: 'East Side',       liveCount: 94),
  Venue(id: 'fabric', name: 'Fabric',          neighborhood: 'West End',        liveCount: 228),
  Venue(id: 'arena',  name: 'Arena',           neighborhood: 'South District',  liveCount: 451),
  Venue(id: 'onyx',   name: 'Onyx',            neighborhood: 'Waterfront',      liveCount: 136),
];

final List<Profile> kMockProfiles = [
  const Profile(id:'1',name:'Zara',age:26,location:'Near the bar',pronouns:'she/her',
    bio:'Third espresso martini deep. Ask me about the terrace 🌙',
    tags:['House music','Night owl','Deep talker'],
    photoUrl:'https://images.unsplash.com/photo-1529626455594-4ff0802cfb7e?w=400&q=80',
    distance:'12m away',isNew:true,
    gender:'Woman',showGender:true,orientation:'Straight',showOrientation:true),
  const Profile(id:'2',name:'Kai',age:28,location:'Main floor',pronouns:'they/them',
    bio:'Every Friday since opening. I know the best corners here 🎶',
    tags:['Regulars','Techno','Laid-back'],
    photoUrl:'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400&q=80',
    distance:'5m away',
    gender:'Beyond Binary',showGender:true,orientation:'Queer',showOrientation:true),
  const Profile(id:'3',name:'Sasha',age:24,location:'Dance floor',pronouns:'she/her',
    bio:'Berlin mode activated. Show me the afterparty ✨',
    tags:['Dancer','Adventurous','Spontaneous'],
    photoUrl:'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&q=80',
    distance:'3m away',isNew:true,
    gender:'Woman',showGender:true,orientation:'Bisexual',showOrientation:false),
  const Profile(id:'4',name:'River',age:30,location:'Rooftop',pronouns:'they/them',
    bio:'Whiskey sour on the rooftop. Come find me 🥃',
    tags:['Chill vibes','Music lover','Romantic'],
    photoUrl:'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&q=80',
    distance:'20m away',
    gender:'Man',showGender:false,orientation:'Gay',showOrientation:true),
  const Profile(id:'5',name:'Maya',age:25,location:'Entrance',pronouns:'she/her',
    bio:'First time here, someone explain this place 👀',
    tags:['Funny','Outgoing','Social butterfly'],
    photoUrl:'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=400&q=80',
    distance:'8m away',
    gender:'Woman',showGender:true,orientation:'Straight',showOrientation:false),
  const Profile(id:'6',name:'Leo',age:27,location:'DJ booth area',pronouns:'he/him',
    bio:'DJ peaks at 02:00. Trust the data 📊',
    tags:['Techno','Ambitious','Night owl'],
    photoUrl:'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=400&q=80',
    distance:'15m away',
    gender:'Man',showGender:true,orientation:'Straight',showOrientation:true),
  const Profile(id:'7',name:'Luna',age:23,location:'DJ booth',pronouns:'she/her',
    bio:'Requesting songs all night — I know the DJ 🎵',
    tags:['Music lover','Flirty','Outgoing'],
    photoUrl:'https://images.unsplash.com/photo-1488426862026-3ee34a7d66df?w=400&q=80',
    distance:'6m away',isNew:true,
    gender:'Woman',showGender:true,orientation:'Pansexual',showOrientation:true),
  const Profile(id:'8',name:'Jake',age:29,location:'Smoking area',pronouns:'he/him',
    bio:'Came for one drink. Now I\'m here. No regrets.',
    tags:['Spontaneous','Chill vibes','Funny'],
    photoUrl:'https://images.unsplash.com/photo-1463453091185-61582044d556?w=400&q=80',
    distance:'22m away',
    gender:'Man',showGender:true,orientation:'Straight',showOrientation:true),
  const Profile(id:'9',name:'Mia',age:27,location:'VIP section',pronouns:'she/her',
    bio:'VIP pass for tonight\'s show — come say hi 💜',
    tags:['Social butterfly','Passionate','Night owl'],
    photoUrl:'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=400&q=80',
    distance:'18m away'),
  const Profile(id:'10',name:'Rafi',age:31,location:'Bar',pronouns:'he/him',
    bio:'Professional bartender, completely off duty tonight 🍸',
    tags:['Laid-back','Deep talker','Creative'],
    photoUrl:'https://images.unsplash.com/photo-1552058544-f2b08422138a?w=400&q=80',
    distance:'4m away'),
  const Profile(id:'11',name:'Jade',age:22,location:'Entrance',pronouns:'she/her',
    bio:'Just got here — show me around? First time in this venue',
    tags:['Adventurous','Funny','Free spirit'],
    photoUrl:'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&q=80',
    distance:'2m away',isNew:true),
  const Profile(id:'12',name:'Finn',age:26,location:'Terrace',pronouns:'he/him',
    bio:'Philosophy student by day, this by night. Ask me anything.',
    tags:['Intellectual','Deep talker','Romantic'],
    photoUrl:'https://images.unsplash.com/photo-1543610892-0b1f7e6d8ac1?w=400&q=80',
    distance:'30m away'),
  const Profile(id:'13',name:'Isla',age:28,location:'Dance floor',pronouns:'she/her',
    bio:'Dancing is my therapy. Join me or watch me shine 💃',
    tags:['Dancer','Passionate','Free spirit'],
    photoUrl:'https://images.unsplash.com/photo-1554151228-14d9def656e4?w=400&q=80',
    distance:'7m away'),
  const Profile(id:'14',name:'Cole',age:32,location:'Lounge',pronouns:'he/him',
    bio:'Event photographer shooting tonight. You might be in a shot 📸',
    tags:['Creative','Outgoing','Adventurous'],
    photoUrl:'https://images.unsplash.com/photo-1500517741559-f80c99de5f96?w=400&q=80',
    distance:'11m away'),
  const Profile(id:'15',name:'Nova',age:24,location:'Main floor',pronouns:'she/her',
    bio:'First solo night out. Energy is immaculate in here ⚡',
    tags:['Social butterfly','Spontaneous','Outgoing'],
    photoUrl:'https://images.unsplash.com/photo-1580489944761-15a19d654956?w=400&q=80',
    distance:'9m away',isNew:true),
  const Profile(id:'16',name:'Ash',age:27,location:'Rooftop',pronouns:'they/them',
    bio:'Rooftop > dancefloor. Prove me wrong.',
    tags:['Chill vibes','Good listener','Mysterious'],
    photoUrl:'https://images.unsplash.com/photo-1568602471122-7832951cc4c5?w=400&q=80',
    distance:'25m away'),
  const Profile(id:'17',name:'Ruby',age:25,location:'Bar',pronouns:'she/her',
    bio:'On my third cocktail. Vibrating at a different frequency 🌊',
    tags:['Funny','Social butterfly','Laid-back'],
    photoUrl:'https://images.unsplash.com/photo-1531746020798-e6953c6e8e04?w=400&q=80',
    distance:'3m away'),
  const Profile(id:'18',name:'Dex',age:29,location:'DJ area',pronouns:'he/him',
    bio:'Studied music production in Berlin. The drop is everything.',
    tags:['Music lover','Night owl','Techno'],
    photoUrl:'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=400&q=80',
    distance:'14m away'),
  const Profile(id:'19',name:'Aria',age:23,location:'Dance floor',pronouns:'she/her',
    bio:'Ask me about underground raves — I\'ve been to the best ones',
    tags:['Adventurous','Dancer','Free spirit'],
    photoUrl:'https://images.unsplash.com/photo-1548142813-c348350df52b?w=400&q=80',
    distance:'6m away',isNew:true),
  const Profile(id:'20',name:'Noel',age:30,location:'Lounge',pronouns:'he/him',
    bio:'Just moved to the city this week. Show me what it\'s about 🏙️',
    tags:['Spontaneous','Deep talker','Outgoing'],
    photoUrl:'https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?w=400&q=80',
    distance:'16m away',isNew:true),
  const Profile(id:'21',name:'Kira',age:26,location:'VIP',pronouns:'she/her',
    bio:'Works in fashion, lives for nights like this 🖤',
    tags:['Creative','Passionate','Mysterious'],
    photoUrl:'https://images.unsplash.com/photo-1509803874385-db7a23d6ef9c?w=400&q=80',
    distance:'19m away'),
  const Profile(id:'22',name:'Eli',age:28,location:'Bar',pronouns:'they/them',
    bio:'Software dev at a startup. 100% off the grid tonight 🛸',
    tags:['Intellectual','Funny','Laid-back'],
    photoUrl:'https://images.unsplash.com/photo-1547425260-76bcadfb4f2c?w=400&q=80',
    distance:'5m away'),
  const Profile(id:'23',name:'Sage',age:24,location:'Entrance',pronouns:'they/them',
    bio:'Came with friends, already lost them. Independent now 😂',
    tags:['Funny','Adventurous','Social butterfly'],
    photoUrl:'https://images.unsplash.com/photo-1519058082700-08a0b56da9b4?w=400&q=80',
    distance:'1m away',isNew:true),
  const Profile(id:'24',name:'Theo',age:31,location:'Terrace',pronouns:'he/him',
    bio:'Chef who just got off a late shift. Feed me compliments 🍳',
    tags:['Creative','Spontaneous','Good listener'],
    photoUrl:'https://images.unsplash.com/photo-1530268729831-4b0b9e170218?w=400&q=80',
    distance:'28m away'),
  const Profile(id:'25',name:'Cleo',age:25,location:'Main floor',pronouns:'she/her',
    bio:'Travel photographer back from Ibiza. Every club tells a story 📷',
    tags:['Creative','Adventurous','Free spirit'],
    photoUrl:'https://images.unsplash.com/photo-1507081323647-4d250478b919?w=400&q=80',
    distance:'10m away'),
  const Profile(id:'26',name:'Marcus',age:27,location:'Dance floor',pronouns:'he/him',
    bio:'DJing here next week. Scouting the crowd tonight 🎧',
    tags:['Music lover','Night owl','Outgoing'],
    photoUrl:'https://images.unsplash.com/photo-1531384441138-2736e62e0919?w=400&q=80',
    distance:'8m away'),
  const Profile(id:'27',name:'Zoe',age:23,location:'Bar',pronouns:'she/her',
    bio:'Med student stress-testing the social scene. It\'s research 🩺',
    tags:['Funny','Intellectual','Social butterfly'],
    photoUrl:'https://images.unsplash.com/photo-1528892952291-009c663ce843?w=400&q=80',
    distance:'4m away'),
  const Profile(id:'28',name:'Reid',age:29,location:'Rooftop',pronouns:'he/him',
    bio:'Finance bro who secretly loves underground techno. Don\'t tell anyone.',
    tags:['Mysterious','Night owl','Deep talker'],
    photoUrl:'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=400&q=80',
    distance:'23m away'),
  const Profile(id:'29',name:'Lena',age:26,location:'VIP',pronouns:'she/her',
    bio:'Art director — I designed the visuals for this venue 🎨',
    tags:['Creative','Passionate','Romantic'],
    photoUrl:'https://images.unsplash.com/photo-1487412720507-e7ab37603c6f?w=400&q=80',
    distance:'17m away'),
  const Profile(id:'30',name:'Omar',age:28,location:'Main floor',pronouns:'he/him',
    bio:'Just out from a month in the studio. First breath of air 🌬️',
    tags:['Music lover','Chill vibes','Deep talker'],
    photoUrl:'https://images.unsplash.com/photo-1566492031773-4f4e44671857?w=400&q=80',
    distance:'13m away'),
];

// ─────────────────────────────────────────────────────────
//  BLOCKED USERS STORE — in-memory singleton for this session
// ─────────────────────────────────────────────────────────
class BlockedUsersStore {
  BlockedUsersStore._();
  static final Set<String>   _ids      = {};
  static final List<Profile> _profiles = [];

  static Set<String>   get blockedIds      => Set.unmodifiable(_ids);
  static List<Profile> get blockedProfiles => List.unmodifiable(_profiles);

  static void block(Profile p) {
    if (_ids.add(p.id)) _profiles.add(p);
  }

  static void unblock(String id) {
    _ids.remove(id);
    _profiles.removeWhere((p) => p.id == id);
  }
}

List<Match> kMockMatches = [
  Match(id:'m1',profile:kMockProfiles[0],
    matchedAt:DateTime.now().subtract(const Duration(minutes:15)),
    messages:[
      Message(id:'1',senderId:'1',text:"Hey! I saw you at the bar earlier 👀",
          timestamp:DateTime.now().subtract(const Duration(minutes:14)),isRead:true),
      Message(id:'2',senderId:'me',text:"Ha! Small world — packed tonight",
          timestamp:DateTime.now().subtract(const Duration(minutes:12)),isRead:true),
      Message(id:'3',senderId:'1',text:"Are you heading to the rooftop after? 🌙",
          timestamp:DateTime.now().subtract(const Duration(minutes:5)),isRead:false),
    ]),
  Match(id:'m2',profile:kMockProfiles[2],
    matchedAt:DateTime.now().subtract(const Duration(minutes:40)),
    messages:[
      Message(id:'4',senderId:'me',text:"Love your energy on the dance floor!",
          timestamp:DateTime.now().subtract(const Duration(minutes:38)),isRead:true),
      Message(id:'5',senderId:'3',text:"Thank you!! This DJ is killing it 🔥",
          timestamp:DateTime.now().subtract(const Duration(minutes:35)),isRead:true),
    ]),
  Match(id:'m3',profile:kMockProfiles[4],
    matchedAt:DateTime.now().subtract(const Duration(hours:1)),
    messages:[]),
];
