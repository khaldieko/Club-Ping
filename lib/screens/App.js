// ============================================================
// ClubPing — Full Expo / React Native App
// Compatible with Expo Snack (snack.expo.dev) & Expo Go
// React Navigation v6 (most stable in Snack as of 2025)
// ============================================================

import React, { useState } from 'react';
import {
  View,
  Text,
  TextInput,
  Pressable,
  ScrollView,
  StyleSheet,
  SafeAreaView,
  KeyboardAvoidingView,
  Platform,
  Image,
  Alert,
  StatusBar,
} from 'react-native';
import { NavigationContainer } from '@react-navigation/native';
import { createNativeStackNavigator } from '@react-navigation/native-stack';

const Stack = createNativeStackNavigator();

// ─────────────────────────────────────────
// THEME CONSTANTS
// ─────────────────────────────────────────
const COLORS = {
  bg: '#030008',
  bg2: '#0a0018',
  neon: '#a020f0',
  neon2: '#cc44ff',
  neon3: '#ee88ff',
  pink: '#e040cc',
  cyan: '#00e5ff',
  green: '#00ff88',
  text: '#e8d5ff',
  muted: 'rgba(200,170,240,0.55)',
  border: 'rgba(160,32,240,0.3)',
  border2: 'rgba(160,32,240,0.55)',
  cardBg: 'rgba(10,0,24,0.95)',
  inputBg: 'rgba(255,255,255,0.06)',
};

const PERSONALITY_TAGS = [
  'Adventurous', 'Chill vibes', 'Flirty', 'Deep talker', 'Party animal',
  'Good listener', 'Spontaneous', 'Laid-back', 'Ambitious', 'Creative',
  'Funny', 'Mysterious', 'Outgoing', 'Intellectual', 'Free spirit',
  'Romantic', 'Sarcastic', 'Passionate', 'Empathetic', 'Night owl',
  'Music lover', 'Foodie', 'Dancer', 'Introvert', 'Social butterfly',
];

const GENDERS = ['Woman', 'Man', 'Non-binary', 'Trans woman', 'Trans man', 'Prefer not to say'];

// ─────────────────────────────────────────
// REUSABLE COMPONENTS
// ─────────────────────────────────────────

// Animated pulsing dot
function LiveDot({ color = COLORS.pink }) {
  return <View style={[styles.liveDot, { backgroundColor: color }]} />;
}

// Venue status pill shown on splash
function VenuePill() {
  return (
    <View style={styles.venuePill}>
      <LiveDot />
      <Text style={styles.venuePillText}>VOID Nightclub  ·  312 inside now</Text>
    </View>
  );
}

// Clipped-corner primary button (mimics the clip-path polygon look)
function PrimaryButton({ label, onPress, style }) {
  return (
    <Pressable
      onPress={onPress}
      style={({ pressed }) => [styles.primaryBtn, style, pressed && { opacity: 0.82 }]}
    >
      <Text style={styles.primaryBtnText}>{label}</Text>
    </Pressable>
  );
}

// Ghost / outline button
function GhostButton({ label, onPress, style }) {
  return (
    <Pressable
      onPress={onPress}
      style={({ pressed }) => [styles.ghostBtn, style, pressed && { opacity: 0.7 }]}
    >
      <Text style={styles.ghostBtnText}>{label}</Text>
    </Pressable>
  );
}

// Styled text input
function StyledInput({ label, ...props }) {
  const [focused, setFocused] = useState(false);
  return (
    <View style={styles.inputGroup}>
      {label && <Text style={styles.inputLabel}>{label}</Text>}
      <TextInput
        style={[styles.input, focused && styles.inputFocused]}
        placeholderTextColor="rgba(170,140,220,0.4)"
        onFocus={() => setFocused(true)}
        onBlur={() => setFocused(false)}
        {...props}
      />
    </View>
  );
}

// Step progress bar
function ProgressBar({ step, total }) {
  const pct = `${Math.round((step / total) * 100)}%`;
  return (
    <View style={styles.progressTrack}>
      <View style={[styles.progressFill, { width: pct }]} />
    </View>
  );
}

// Step header with back button
function StepHeader({ navigation, step, total, title }) {
  return (
    <View>
      <View style={styles.stepHeader}>
        <Pressable onPress={() => navigation.goBack()} style={styles.backBtn}>
          <Text style={styles.backBtnText}>‹</Text>
        </Pressable>
        <View>
          <Text style={styles.stepLabel}>Step {step} of {total}</Text>
          <Text style={styles.stepTitle}>{title}</Text>
        </View>
      </View>
      <ProgressBar step={step} total={total} />
    </View>
  );
}

// ─────────────────────────────────────────
// SCREEN 1 — SPLASH / LOGIN
// ─────────────────────────────────────────
function SplashScreen({ navigation }) {
  return (
    <SafeAreaView style={styles.safeArea}>
      <StatusBar barStyle="light-content" backgroundColor={COLORS.bg} />
      <View style={styles.splashContainer}>

        {/* Logo section */}
        <View style={styles.logoSection}>
          <View style={styles.logoGlow} />
          <Text style={styles.logoText}>
            CLUB<Text style={styles.logoPing}>PING</Text>
          </Text>
          <Text style={styles.tagline}>PROXIMITY · CONNECTION · TONIGHT</Text>
          <View style={{ height: 20 }} />
          <VenuePill />
        </View>

        {/* Buttons */}
        <View style={styles.splashButtons}>
          <PrimaryButton
            label="CREATE PROFILE"
            onPress={() => navigation.navigate('Step1Phone')}
          />
          <View style={{ height: 12 }} />
          <GhostButton
            label="Already have an account? Log in"
            onPress={() => navigation.navigate('Login')}
          />
        </View>

      </View>
    </SafeAreaView>
  );
}

// ─────────────────────────────────────────
// SCREEN 2 — LOGIN
// ─────────────────────────────────────────
function LoginScreen({ navigation }) {
  const [phone, setPhone] = useState('');
  const [password, setPassword] = useState('');

  function handleLogin() {
    if (!phone || !password) {
      Alert.alert('Missing details', 'Please enter your phone number and password.');
      return;
    }
    navigation.navigate('Dashboard', { name: 'You' });
  }

  return (
    <SafeAreaView style={styles.safeArea}>
      <StatusBar barStyle="light-content" backgroundColor={COLORS.bg} />
      <KeyboardAvoidingView
        style={{ flex: 1 }}
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      >
        <ScrollView contentContainerStyle={styles.authContainer} keyboardShouldPersistTaps="handled">

          {/* Back */}
          <Pressable onPress={() => navigation.goBack()} style={styles.backBtn}>
            <Text style={styles.backBtnText}>‹</Text>
          </Pressable>

          <Text style={styles.authTitle}>Welcome back</Text>
          <Text style={styles.authSub}>Log in to your ClubPing account</Text>

          <View style={styles.card}>
            <StyledInput
              label="Phone number"
              placeholder="+1 (000) 000-0000"
              keyboardType="phone-pad"
              value={phone}
              onChangeText={setPhone}
            />
            <View style={{ height: 14 }} />
            <StyledInput
              label="Password"
              placeholder="Enter your password"
              secureTextEntry
              value={password}
              onChangeText={setPassword}
            />
          </View>

          <View style={{ height: 20 }} />
          <PrimaryButton label="LOG IN" onPress={handleLogin} />
          <View style={{ height: 16 }} />

          <Pressable onPress={() => navigation.navigate('Step1Phone')}>
            <Text style={styles.linkText}>Don't have an account? Create one</Text>
          </Pressable>

        </ScrollView>
      </KeyboardAvoidingView>
    </SafeAreaView>
  );
}

// ─────────────────────────────────────────
// SCREEN 3 — STEP 1: PHONE
// ─────────────────────────────────────────
function Step1PhoneScreen({ navigation }) {
  const [phone, setPhone] = useState('');

  return (
    <SafeAreaView style={styles.safeArea}>
      <StatusBar barStyle="light-content" backgroundColor={COLORS.bg} />
      <KeyboardAvoidingView style={{ flex: 1 }} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
        <ScrollView contentContainerStyle={styles.stepContainer} keyboardShouldPersistTaps="handled">

          <StepHeader navigation={navigation} step={1} total={5} title="Phone Number" />

          <Text style={[styles.authSub, { marginTop: 20, marginBottom: 8 }]}>
            We'll send a quick verification code. Your number is never shown to others.
          </Text>

          <View style={styles.card}>
            <StyledInput
              label="Mobile number"
              placeholder="+1 (000) 000-0000"
              keyboardType="phone-pad"
              value={phone}
              onChangeText={setPhone}
            />
          </View>

          <View style={{ height: 24 }} />
          <PrimaryButton
            label="CONTINUE →"
            onPress={() => navigation.navigate('Step2Name')}
          />

        </ScrollView>
      </KeyboardAvoidingView>
    </SafeAreaView>
  );
}

// ─────────────────────────────────────────
// SCREEN 4 — STEP 2: NAME, AGE, GENDER
// ─────────────────────────────────────────
function Step2NameScreen({ navigation }) {
  const [name, setName] = useState('');
  const [age, setAge] = useState('');
  const [gender, setGender] = useState('');

  return (
    <SafeAreaView style={styles.safeArea}>
      <StatusBar barStyle="light-content" backgroundColor={COLORS.bg} />
      <KeyboardAvoidingView style={{ flex: 1 }} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
        <ScrollView contentContainerStyle={styles.stepContainer} keyboardShouldPersistTaps="handled">

          <StepHeader navigation={navigation} step={2} total={5} title="About You" />

          <View style={[styles.card, { marginTop: 20 }]}>
            <StyledInput
              label="First name"
              placeholder="What do people call you?"
              value={name}
              onChangeText={setName}
            />
            <View style={{ height: 14 }} />
            <StyledInput
              label="Age"
              placeholder="Must be 18+"
              keyboardType="number-pad"
              value={age}
              onChangeText={setAge}
            />
          </View>

          {/* Gender selection */}
          <Text style={[styles.inputLabel, { marginTop: 20, marginBottom: 10 }]}>Gender</Text>
          <View style={styles.genderGrid}>
            {GENDERS.map((g) => (
              <Pressable
                key={g}
                onPress={() => setGender(g)}
                style={[styles.genderPill, gender === g && styles.genderPillSelected]}
              >
                <Text style={[styles.genderPillText, gender === g && styles.genderPillTextSelected]}>
                  {g}
                </Text>
              </Pressable>
            ))}
          </View>

          <View style={{ height: 24 }} />
          <PrimaryButton
            label="CONTINUE →"
            onPress={() => navigation.navigate('Step3Photo', { name: name || 'You' })}
          />

        </ScrollView>
      </KeyboardAvoidingView>
    </SafeAreaView>
  );
}

// ─────────────────────────────────────────
// SCREEN 5 — STEP 3: PHOTO
// ─────────────────────────────────────────
function Step3PhotoScreen({ navigation, route }) {
  const { name } = route.params || {};

  return (
    <SafeAreaView style={styles.safeArea}>
      <StatusBar barStyle="light-content" backgroundColor={COLORS.bg} />
      <ScrollView contentContainerStyle={styles.stepContainer}>

        <StepHeader navigation={navigation} step={3} total={5} title="Your Photo" />

        <Text style={[styles.authSub, { marginTop: 20, textAlign: 'center' }]}>
          Add a photo so people can recognise you tonight.
        </Text>

        {/* Photo upload zone */}
        <Pressable
          style={styles.photoZone}
          onPress={() => Alert.alert('Photo upload', 'In a full build this opens the camera or photo library via expo-image-picker.')}
        >
          {/* Camera icon drawn with shapes */}
          <View style={styles.photoIconOuter}>
            <View style={styles.photoIconInner} />
          </View>
          <Text style={styles.photoZoneLabel}>Tap to add photo</Text>
          <Text style={styles.photoZoneSub}>JPG or PNG · Max 10MB</Text>
        </Pressable>

        <Pressable style={{ alignSelf: 'center', marginTop: 12 }} onPress={() => navigation.navigate('Step4Vibe', { name })}>
          <Text style={styles.linkText}>Skip for now</Text>
        </Pressable>

        <View style={{ height: 24 }} />
        <PrimaryButton
          label="CONTINUE →"
          onPress={() => navigation.navigate('Step4Vibe', { name })}
        />

      </ScrollView>
    </SafeAreaView>
  );
}

// ─────────────────────────────────────────
// SCREEN 6 — STEP 4: PERSONALITY TAGS
// ─────────────────────────────────────────
function Step4VibeScreen({ navigation, route }) {
  const { name } = route.params || {};
  const [selected, setSelected] = useState(new Set());

  function toggleTag(tag) {
    setSelected((prev) => {
      const next = new Set(prev);
      if (next.has(tag)) {
        next.delete(tag);
      } else if (next.size < 5) {
        next.add(tag);
      }
      return next;
    });
  }

  return (
    <SafeAreaView style={styles.safeArea}>
      <StatusBar barStyle="light-content" backgroundColor={COLORS.bg} />
      <ScrollView contentContainerStyle={styles.stepContainer}>

        <StepHeader navigation={navigation} step={4} total={5} title="Your Vibe" />

        <Text style={[styles.authSub, { marginTop: 16, marginBottom: 4 }]}>
          Choose up to{' '}
          <Text style={{ color: COLORS.neon3, fontWeight: '600' }}>5 tags</Text>
          {' '}that describe your personality tonight.
        </Text>

        {/* Tag grid */}
        <View style={styles.tagGrid}>
          {PERSONALITY_TAGS.map((tag) => {
            const isSelected = selected.has(tag);
            const isDisabled = !isSelected && selected.size >= 5;
            return (
              <Pressable
                key={tag}
                onPress={() => toggleTag(tag)}
                style={[
                  styles.tag,
                  isSelected && styles.tagSelected,
                  isDisabled && styles.tagDisabled,
                ]}
              >
                <Text style={[styles.tagText, isSelected && styles.tagTextSelected]}>
                  {tag}
                </Text>
              </Pressable>
            );
          })}
        </View>

        {/* Counter */}
        <Text style={styles.tagCounter}>{selected.size} / 5 selected</Text>

        <View style={{ height: 24 }} />
        <PrimaryButton
          label="LET'S GO →"
          onPress={() => navigation.navigate('Success', { name })}
        />

      </ScrollView>
    </SafeAreaView>
  );
}

// ─────────────────────────────────────────
// SCREEN 7 — STEP 5: SUCCESS
// ─────────────────────────────────────────
function SuccessScreen({ navigation, route }) {
  const { name } = route.params || {};

  return (
    <SafeAreaView style={styles.safeArea}>
      <StatusBar barStyle="light-content" backgroundColor={COLORS.bg} />
      <View style={styles.successContainer}>

        {/* Checkmark ring */}
        <View style={styles.successRing}>
          <View style={styles.successRingInner} />
          <Text style={styles.successCheck}>✓</Text>
        </View>

        <Text style={styles.successTitle}>You're In.</Text>
        <Text style={styles.successSub}>
          Your profile is live at VOID Nightclub.{'\n'}Start discovering who's here tonight.
        </Text>

        <PrimaryButton
          label="START DISCOVERING →"
          onPress={() => navigation.navigate('Dashboard', { name: name || 'You' })}
          style={{ width: '100%' }}
        />

      </View>
    </SafeAreaView>
  );
}

// ─────────────────────────────────────────
// SCREEN 8 — DASHBOARD
// ─────────────────────────────────────────

// Profile card shown in the swipe stack
function ProfileCard({ profile }) {
  return (
    <View style={styles.profileCard}>
      {/* Avatar */}
      <View style={styles.avatarRing}>
        <Text style={styles.avatarInitial}>{profile.initial}</Text>
      </View>

      <View style={styles.profileInfo}>
        <View style={styles.profileNameRow}>
          <Text style={styles.profileName}>{profile.name}</Text>
          <Text style={styles.profileAge}>{profile.age}</Text>
        </View>
        <View style={styles.profileLocRow}>
          <View style={styles.locDot} />
          <Text style={styles.profileLoc}>{profile.loc}</Text>
        </View>
        <Text style={styles.profileBio}>{profile.bio}</Text>
        <View style={styles.profileTags}>
          {profile.tags.map((t) => (
            <View key={t} style={styles.profileTag}>
              <Text style={styles.profileTagText}>{t}</Text>
            </View>
          ))}
        </View>
      </View>
    </View>
  );
}

// Bottom nav tab button
function NavTab({ label, active, onPress, icon }) {
  return (
    <Pressable onPress={onPress} style={styles.navTab}>
      <Text style={[styles.navTabIcon, active && styles.navTabIconActive]}>{icon}</Text>
      <Text style={[styles.navTabLabel, active && styles.navTabLabelActive]}>{label}</Text>
    </Pressable>
  );
}

const MOCK_PROFILES = [
  { name: 'ZARA',  age: 26, initial: 'Z', loc: 'NEAR BAR',    bio: 'Third espresso martini deep. Ask me about the terrace.',        tags: ['HOUSE', 'LATE NIGHT', 'ROOFTOP'] },
  { name: 'KAI',   age: 28, initial: 'K', loc: 'MAIN FLOOR',  bio: 'Every Friday since opening. I know the best corners.',          tags: ['DEEP CUTS', 'REGULARS'] },
  { name: 'SASHA', age: 24, initial: 'S', loc: 'DANCE FLOOR', bio: 'Berlin mode activated. Show me the afterparty.',                tags: ['TECHNO', 'DJ SET'] },
  { name: 'RIVER', age: 30, initial: 'R', loc: 'ROOFTOP',     bio: 'Whiskey sour on the roof. Come find me.',                      tags: ['ROOFTOP', 'LATE NIGHT'] },
  { name: 'MAYA',  age: 25, initial: 'M', loc: 'ENTRANCE',    bio: 'First time here. Someone explain this place.',                 tags: ['BAR', 'FIRST TIME'] },
  { name: 'LEO',   age: 27, initial: 'L', loc: 'DJ BOOTH',    bio: 'DJ peaks at 02:00. Trust the data.',                           tags: ['HOUSE', 'TECHNO'] },
];

const QUICK_REPLIES = ['HEY', 'WHERE ARE YOU?', 'WANT TO DANCE?', 'MEET AT BAR?', 'THIS SET IS FIRE'];
const AUTO_REPLIES  = ['NEAR THE PURPLE LIGHTS!', 'BAR IN 5?', 'YES! BEEN WANTING TO TALK', "LET'S GO", 'THIS TRACK IS EVERYTHING'];

function DashboardScreen({ navigation, route }) {
  const { name } = route.params || {};
  const [activeTab, setActiveTab]   = useState('discover');
  const [cardIndex, setCardIndex]   = useState(0);
  const [matches, setMatches]       = useState([]);
  const [pingsSent, setPingsSent]   = useState(0);
  const [chatTarget, setChatTarget] = useState(null);
  const [messages, setMessages]     = useState({});   // { profileName: [{from,text,ts}] }
  const [inputText, setInputText]   = useState('');

  const currentProfile = MOCK_PROFILES[cardIndex];

  // Swipe action
  function swipe(direction) {
    if (!currentProfile) return;
    if (direction === 'right' || direction === 'super') {
      setPingsSent((p) => p + 1);
      // ~60% match rate
      if (Math.random() > 0.4) {
        setMatches((prev) => {
          if (prev.find((m) => m.name === currentProfile.name)) return prev;
          return [currentProfile, ...prev];
        });
        Alert.alert(
          '⬦  PING MATCHED',
          `Mutual signal detected!\n${currentProfile.name} is in this venue now.`,
          [
            { text: 'Continue Scanning', style: 'cancel' },
            { text: 'Open Channel', onPress: () => { setActiveTab('pings'); openChat(currentProfile); } },
          ]
        );
      }
    }
    setCardIndex((i) => Math.min(i + 1, MOCK_PROFILES.length));
  }

  // Open a chat thread
  function openChat(profile) {
    setChatTarget(profile);
    setActiveTab('chat');
  }

  // Send message
  function sendMessage(text) {
    if (!text.trim() || !chatTarget) return;
    const ts = new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
    const newMsg = { from: 'me', text: text.trim(), ts };
    setMessages((prev) => ({
      ...prev,
      [chatTarget.name]: [...(prev[chatTarget.name] || []), newMsg],
    }));
    setInputText('');
    // Auto-reply after delay
    setTimeout(() => {
      const reply = AUTO_REPLIES[Math.floor(Math.random() * AUTO_REPLIES.length)];
      const replyTs = new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
      setMessages((prev) => ({
        ...prev,
        [chatTarget.name]: [...(prev[chatTarget.name] || []), { from: 'them', text: reply, ts: replyTs }],
      }));
    }, 900 + Math.random() * 700);
  }

  // ── DISCOVER TAB ──
  function DiscoverTab() {
    return (
      <View style={styles.discoverContainer}>
        {currentProfile ? (
          <ProfileCard profile={currentProfile} />
        ) : (
          <View style={styles.emptyCard}>
            <Text style={styles.emptyCardTitle}>SCAN COMPLETE</Text>
            <Text style={styles.emptyCardSub}>All targets scanned.{'\n'}New subjects arriving shortly.</Text>
          </View>
        )}

        {/* Action buttons */}
        <View style={styles.actionRow}>
          <Pressable style={styles.actionBtnNo}  onPress={() => swipe('left')}>
            <Text style={styles.actionBtnNoText}>✕</Text>
          </Pressable>
          <Pressable style={styles.actionBtnYes} onPress={() => swipe('right')}>
            <Text style={styles.actionBtnYesText}>⬦</Text>
          </Pressable>
          <Pressable style={styles.actionBtnSup} onPress={() => swipe('super')}>
            <Text style={styles.actionBtnSupText}>△</Text>
          </Pressable>
        </View>

        {/* Filter pills */}
        <ScrollView horizontal showsHorizontalScrollIndicator={false} style={styles.filterRow} contentContainerStyle={{ paddingHorizontal: 16, gap: 8 }}>
          {['ALL', 'NEARBY', 'WOMEN', 'MEN', 'NB'].map((f) => (
            <View key={f} style={styles.filterPill}>
              <Text style={styles.filterPillText}>{f}</Text>
            </View>
          ))}
        </ScrollView>
      </View>
    );
  }

  // ── PINGS / MATCHES TAB ──
  function PingsTab() {
    return (
      <ScrollView style={{ flex: 1 }} contentContainerStyle={{ padding: 16 }}>
        <Text style={styles.sectionLabel}>NEW MATCHES // TONIGHT</Text>
        {matches.length === 0 ? (
          <Text style={styles.emptyText}>No connections yet — start scanning</Text>
        ) : (
          <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ marginBottom: 16 }} contentContainerStyle={{ gap: 12 }}>
            {matches.map((m) => (
              <Pressable key={m.name} onPress={() => openChat(m)} style={styles.matchBubble}>
                <View style={styles.matchAvatarWrap}>
                  <Text style={styles.matchAvatarText}>{m.initial}</Text>
                </View>
                <Text style={styles.matchBubbleName}>{m.name}</Text>
              </Pressable>
            ))}
          </ScrollView>
        )}

        <Text style={styles.sectionLabel}>ACTIVE THREADS</Text>
        {matches.length === 0 ? (
          <Text style={styles.emptyText}>Match with someone to start chatting</Text>
        ) : (
          matches.map((m) => {
            const thread = messages[m.name] || [];
            const last = thread[thread.length - 1];
            return (
              <Pressable key={m.name} onPress={() => openChat(m)} style={styles.threadRow}>
                <View style={styles.threadAvatar}>
                  <Text style={styles.threadAvatarText}>{m.initial}</Text>
                </View>
                <View style={{ flex: 1 }}>
                  <Text style={styles.threadName}>{m.name}</Text>
                  <Text style={styles.threadPreview} numberOfLines={1}>
                    {last ? (last.from === 'me' ? `YOU: ${last.text}` : last.text) : 'MATCH PENDING — OPEN CHANNEL'}
                  </Text>
                </View>
                {!last && <View style={styles.unreadDot} />}
              </Pressable>
            );
          })
        )}
      </ScrollView>
    );
  }

  // ── CHAT TAB ──
  function ChatTab() {
    const thread = chatTarget ? (messages[chatTarget.name] || []) : [];
    return (
      <KeyboardAvoidingView style={{ flex: 1 }} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
        {/* Chat header */}
        {chatTarget && (
          <View style={styles.chatHeader}>
            <Pressable onPress={() => { setChatTarget(null); setActiveTab('pings'); }} style={styles.backBtn}>
              <Text style={styles.backBtnText}>‹</Text>
            </Pressable>
            <View style={styles.chatAvatar}>
              <Text style={styles.chatAvatarText}>{chatTarget.initial}</Text>
            </View>
            <View style={{ flex: 1 }}>
              <Text style={styles.chatName}>{chatTarget.name}</Text>
              <Text style={styles.chatStatus}>AT VENUE NOW</Text>
            </View>
            <View style={styles.chatLocTag}>
              <Text style={styles.chatLocTagText}>{chatTarget.loc}</Text>
            </View>
          </View>
        )}

        {!chatTarget && (
          <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center' }}>
            <Text style={styles.emptyText}>Select a match to open a channel</Text>
          </View>
        )}

        {chatTarget && (
          <>
            {/* Match banner */}
            <View style={styles.matchBanner}>
              <Text style={styles.matchBannerTitle}>PING ESTABLISHED</Text>
              <Text style={styles.matchBannerSub}>MUTUAL MATCH · SAME VENUE · ACT NOW</Text>
            </View>

            {/* Messages */}
            <ScrollView style={{ flex: 1 }} contentContainerStyle={{ padding: 14, gap: 8 }}>
              {thread.length === 0 && (
                <Text style={[styles.emptyText, { textAlign: 'center', marginTop: 24 }]}>
                  CHANNEL OPEN — TRANSMIT FIRST
                </Text>
              )}
              {thread.map((msg, i) => (
                <View key={i} style={[styles.msgRow, msg.from === 'me' ? styles.msgRowMe : styles.msgRowThem]}>
                  <View style={[styles.msgBubble, msg.from === 'me' ? styles.msgBubbleMe : styles.msgBubbleThem]}>
                    <Text style={[styles.msgText, msg.from === 'me' && { color: '#fff' }]}>{msg.text}</Text>
                  </View>
                  <Text style={styles.msgTime}>{msg.ts}</Text>
                </View>
              ))}
            </ScrollView>

            {/* Quick replies */}
            <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={{ paddingHorizontal: 14, gap: 8, paddingBottom: 4 }}>
              {QUICK_REPLIES.map((q) => (
                <Pressable key={q} onPress={() => sendMessage(q)} style={styles.quickReply}>
                  <Text style={styles.quickReplyText}>{q}</Text>
                </Pressable>
              ))}
            </ScrollView>

            {/* Input */}
            <View style={styles.chatInputRow}>
              <TextInput
                style={styles.chatInput}
                placeholder="TRANSMIT MESSAGE..."
                placeholderTextColor="rgba(170,140,220,0.4)"
                value={inputText}
                onChangeText={setInputText}
                onSubmitEditing={() => sendMessage(inputText)}
                returnKeyType="send"
              />
              <Pressable onPress={() => sendMessage(inputText)} style={styles.sendBtn}>
                <Text style={styles.sendBtnText}>→</Text>
              </Pressable>
            </View>
          </>
        )}
      </KeyboardAvoidingView>
    );
  }

  // ── PROFILE TAB ──
  function ProfileTab() {
    return (
      <ScrollView contentContainerStyle={{ padding: 20 }}>
        <View style={styles.profileTabHeader}>
          <View style={styles.profileTabAvatar}>
            <Text style={styles.profileTabAvatarText}>{name ? name[0].toUpperCase() : 'Y'}</Text>
          </View>
          <View style={{ flex: 1 }}>
            <Text style={styles.profileTabName}>{name || 'YOU'}</Text>
            <Text style={styles.profileTabMeta}>PROFILE ACTIVE</Text>
            <View style={styles.profileTabBadges}>
              <View style={styles.badgeOnline}><Text style={styles.badgeOnlineText}>ONLINE</Text></View>
              <View style={styles.badgeFloor}><Text style={styles.badgeFloorText}>FLOOR 2</Text></View>
            </View>
          </View>
        </View>

        {/* Stats */}
        <View style={styles.statsRow}>
          <View style={styles.statCard}>
            <Text style={styles.statNumber}>{matches.length}</Text>
            <Text style={styles.statLabel}>MATCHES</Text>
          </View>
          <View style={styles.statCard}>
            <Text style={[styles.statNumber, { color: COLORS.cyan }]}>{pingsSent}</Text>
            <Text style={styles.statLabel}>PINGS SENT</Text>
          </View>
          <View style={styles.statCard}>
            <Text style={[styles.statNumber, { color: COLORS.pink }]}>312</Text>
            <Text style={styles.statLabel}>IN VENUE</Text>
          </View>
        </View>

        {/* Settings */}
        <View style={styles.settingsCard}>
          <Text style={styles.sectionLabel}>VISIBILITY SETTINGS</Text>
          {['Show on radar', 'Accept pings', 'Location share'].map((s, i) => (
            <View key={s} style={styles.settingRow}>
              <Text style={styles.settingLabel}>{s}</Text>
              <View style={[styles.toggle, i < 2 && styles.toggleOn]}>
                <View style={[styles.toggleThumb, i < 2 && styles.toggleThumbOn]} />
              </View>
            </View>
          ))}
        </View>

        <View style={{ height: 20 }} />
        <GhostButton
          label="Log out"
          onPress={() => navigation.navigate('Splash')}
        />
      </ScrollView>
    );
  }

  // ── DASHBOARD SHELL ──
  return (
    <SafeAreaView style={styles.safeArea}>
      <StatusBar barStyle="light-content" backgroundColor={COLORS.bg} />

      {/* Top bar */}
      <View style={styles.topBar}>
        <Text style={styles.topBarLogo}>
          CLUB<Text style={{ color: COLORS.neon2 }}>PING</Text>
        </Text>
        <View style={styles.topBarBadge}>
          <LiveDot color={COLORS.pink} />
          <Text style={styles.topBarBadgeText}>312</Text>
        </View>
      </View>

      {/* Tab content */}
      <View style={{ flex: 1 }}>
        {activeTab === 'discover' && <DiscoverTab />}
        {activeTab === 'pings'    && <PingsTab />}
        {activeTab === 'chat'     && <ChatTab />}
        {activeTab === 'profile'  && <ProfileTab />}
      </View>

      {/* Bottom nav */}
      <View style={styles.bottomNav}>
        <NavTab label="DISCOVER" icon="◎" active={activeTab === 'discover'} onPress={() => setActiveTab('discover')} />
        <NavTab label="PINGS"    icon="⬚" active={activeTab === 'pings'}    onPress={() => setActiveTab('pings')} />
        <NavTab label="CHAT"     icon="◻" active={activeTab === 'chat'}     onPress={() => setActiveTab('chat')} />
        <NavTab label="PROFILE"  icon="◯" active={activeTab === 'profile'}  onPress={() => setActiveTab('profile')} />
      </View>
    </SafeAreaView>
  );
}

// ─────────────────────────────────────────
// ROOT NAVIGATOR
// ─────────────────────────────────────────
export default function App() {
  return (
    <NavigationContainer>
      <Stack.Navigator
        initialRouteName="Splash"
        screenOptions={{
          headerShown: false,
          contentStyle: { backgroundColor: COLORS.bg },
          animation: 'slide_from_right',
        }}
      >
        <Stack.Screen name="Splash"     component={SplashScreen} />
        <Stack.Screen name="Login"      component={LoginScreen} />
        <Stack.Screen name="Step1Phone" component={Step1PhoneScreen} />
        <Stack.Screen name="Step2Name"  component={Step2NameScreen} />
        <Stack.Screen name="Step3Photo" component={Step3PhotoScreen} />
        <Stack.Screen name="Step4Vibe"  component={Step4VibeScreen} />
        <Stack.Screen name="Success"    component={SuccessScreen} />
        <Stack.Screen name="Dashboard"  component={DashboardScreen} />
      </Stack.Navigator>
    </NavigationContainer>
  );
}

// ─────────────────────────────────────────
// STYLES
// ─────────────────────────────────────────
const styles = StyleSheet.create({

  // ── LAYOUT
  safeArea: {
    flex: 1,
    backgroundColor: COLORS.bg,
  },

  // ── SPLASH
  splashContainer: {
    flex: 1,
    justifyContent: 'space-between',
    paddingBottom: 48,
  },
  logoSection: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  logoGlow: {
    position: 'absolute',
    width: 320,
    height: 160,
    borderRadius: 160,
    backgroundColor: 'rgba(160,32,240,0.28)',
    // React Native doesn't support CSS blur natively without libraries,
    // so we layer multiple views for a soft glow effect
    shadowColor: COLORS.neon,
    shadowOffset: { width: 0, height: 0 },
    shadowOpacity: 0.9,
    shadowRadius: 60,
    elevation: 20,
  },
  logoText: {
    fontFamily: Platform.OS === 'ios' ? 'System' : 'sans-serif-condensed',
    fontWeight: '900',
    fontSize: 56,
    letterSpacing: 5,
    color: '#fff',
    textShadowColor: 'rgba(160,32,240,0.9)',
    textShadowOffset: { width: 0, height: 0 },
    textShadowRadius: 30,
  },
  logoPing: {
    color: COLORS.neon2,
  },
  tagline: {
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    fontSize: 10,
    letterSpacing: 4,
    color: 'rgba(255,255,255,0.45)',
    marginTop: 6,
  },
  venuePill: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    backgroundColor: 'rgba(140,60,255,0.12)',
    borderWidth: 1,
    borderColor: 'rgba(140,60,255,0.3)',
    borderRadius: 30,
    paddingHorizontal: 16,
    paddingVertical: 8,
  },
  venuePillText: {
    color: 'rgba(255,255,255,0.65)',
    fontSize: 12,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    letterSpacing: 1,
  },
  liveDot: {
    width: 7,
    height: 7,
    borderRadius: 4,
  },
  splashButtons: {
    paddingHorizontal: 24,
  },

  // ── BUTTONS
  primaryBtn: {
    backgroundColor: COLORS.neon,
    borderRadius: 16,
    paddingVertical: 16,
    alignItems: 'center',
    shadowColor: COLORS.neon,
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.5,
    shadowRadius: 14,
    elevation: 8,
  },
  primaryBtnText: {
    color: '#fff',
    fontWeight: '800',
    fontSize: 16,
    letterSpacing: 3,
    fontFamily: Platform.OS === 'ios' ? 'System' : 'sans-serif-condensed',
  },
  ghostBtn: {
    borderRadius: 16,
    paddingVertical: 14,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: 'rgba(140,60,255,0.3)',
  },
  ghostBtnText: {
    color: 'rgba(210,185,255,0.65)',
    fontSize: 14,
  },

  // ── AUTH SCREENS
  authContainer: {
    padding: 24,
    paddingTop: 16,
    flexGrow: 1,
  },
  authTitle: {
    color: '#fff',
    fontSize: 28,
    fontWeight: '800',
    letterSpacing: 1,
    marginTop: 8,
    marginBottom: 6,
  },
  authSub: {
    color: COLORS.muted,
    fontSize: 14,
    lineHeight: 22,
    marginBottom: 20,
  },
  card: {
    backgroundColor: COLORS.cardBg,
    borderRadius: 18,
    borderWidth: 1,
    borderColor: COLORS.border,
    padding: 18,
  },
  inputGroup: {
    marginBottom: 2,
  },
  inputLabel: {
    color: 'rgba(200,170,255,0.7)',
    fontSize: 12,
    fontWeight: '500',
    letterSpacing: 0.5,
    marginBottom: 7,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
  },
  input: {
    backgroundColor: COLORS.inputBg,
    borderWidth: 1,
    borderColor: COLORS.border,
    borderRadius: 14,
    paddingHorizontal: 16,
    paddingVertical: 14,
    color: '#f0e6ff',
    fontSize: 15,
  },
  inputFocused: {
    borderColor: COLORS.neon,
    backgroundColor: 'rgba(140,60,255,0.08)',
  },
  linkText: {
    color: COLORS.neon3,
    fontSize: 13,
    textAlign: 'center',
    textDecorationLine: 'underline',
  },

  // ── STEP SCREENS
  stepContainer: {
    padding: 20,
    paddingTop: 16,
    flexGrow: 1,
  },
  stepHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 14,
  },
  backBtn: {
    width: 38,
    height: 38,
    borderRadius: 10,
    backgroundColor: 'rgba(140,60,255,0.1)',
    borderWidth: 1,
    borderColor: COLORS.border,
    alignItems: 'center',
    justifyContent: 'center',
  },
  backBtnText: {
    color: 'rgba(200,170,255,0.7)',
    fontSize: 24,
    lineHeight: 28,
    marginTop: -2,
  },
  stepLabel: {
    color: COLORS.muted,
    fontSize: 11,
    letterSpacing: 2,
    textTransform: 'uppercase',
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    marginBottom: 3,
  },
  stepTitle: {
    color: '#fff',
    fontSize: 20,
    fontWeight: '800',
    letterSpacing: 1,
  },
  progressTrack: {
    height: 2,
    backgroundColor: 'rgba(140,60,255,0.15)',
    marginTop: 14,
    borderRadius: 2,
  },
  progressFill: {
    height: 2,
    backgroundColor: COLORS.neon2,
    borderRadius: 2,
  },

  // ── GENDER
  genderGrid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 9,
  },
  genderPill: {
    paddingHorizontal: 16,
    paddingVertical: 10,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: 'rgba(140,60,255,0.25)',
    backgroundColor: 'rgba(140,60,255,0.06)',
  },
  genderPillSelected: {
    backgroundColor: 'rgba(140,60,255,0.22)',
    borderColor: COLORS.neon,
  },
  genderPillText: {
    color: 'rgba(200,170,255,0.65)',
    fontSize: 14,
  },
  genderPillTextSelected: {
    color: COLORS.neon3,
  },

  // ── PHOTO ZONE
  photoZone: {
    width: '100%',
    aspectRatio: 1,
    borderRadius: 20,
    borderWidth: 2,
    borderStyle: 'dashed',
    borderColor: 'rgba(140,60,255,0.3)',
    backgroundColor: 'rgba(140,60,255,0.05)',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 10,
    marginTop: 16,
  },
  photoIconOuter: {
    width: 56,
    height: 56,
    borderRadius: 28,
    backgroundColor: 'rgba(140,60,255,0.15)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  photoIconInner: {
    width: 26,
    height: 20,
    borderRadius: 4,
    borderWidth: 1.5,
    borderColor: 'rgba(160,100,255,0.7)',
  },
  photoZoneLabel: {
    color: 'rgba(180,150,230,0.55)',
    fontSize: 14,
  },
  photoZoneSub: {
    color: 'rgba(160,130,210,0.35)',
    fontSize: 11,
  },

  // ── TAGS
  tagGrid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 9,
    marginTop: 12,
  },
  tag: {
    paddingHorizontal: 14,
    paddingVertical: 10,
    borderRadius: 22,
    borderWidth: 1,
    borderColor: 'rgba(140,60,255,0.22)',
    backgroundColor: 'rgba(140,60,255,0.05)',
  },
  tagSelected: {
    backgroundColor: 'rgba(140,60,255,0.2)',
    borderColor: COLORS.neon,
  },
  tagDisabled: {
    opacity: 0.35,
  },
  tagText: {
    color: 'rgba(200,170,255,0.6)',
    fontSize: 13,
  },
  tagTextSelected: {
    color: COLORS.neon3,
  },
  tagCounter: {
    color: COLORS.muted,
    fontSize: 12,
    textAlign: 'right',
    marginTop: 8,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
  },

  // ── SUCCESS
  successContainer: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    padding: 32,
  },
  successRing: {
    width: 100,
    height: 100,
    borderRadius: 50,
    borderWidth: 2,
    borderColor: 'rgba(140,60,255,0.4)',
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: 24,
  },
  successRingInner: {
    position: 'absolute',
    width: 116,
    height: 116,
    borderRadius: 58,
    borderWidth: 1,
    borderColor: 'rgba(140,60,255,0.15)',
  },
  successCheck: {
    color: COLORS.neon2,
    fontSize: 38,
    fontWeight: '700',
  },
  successTitle: {
    color: '#fff',
    fontSize: 40,
    fontWeight: '900',
    letterSpacing: 2,
    textShadowColor: 'rgba(140,60,255,0.8)',
    textShadowOffset: { width: 0, height: 0 },
    textShadowRadius: 24,
    marginBottom: 10,
  },
  successSub: {
    color: COLORS.muted,
    fontSize: 15,
    textAlign: 'center',
    lineHeight: 24,
    marginBottom: 32,
  },

  // ── DASHBOARD TOP BAR
  topBar: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 18,
    paddingVertical: 10,
    borderBottomWidth: 1,
    borderBottomColor: 'rgba(160,32,240,0.18)',
  },
  topBarLogo: {
    color: '#fff',
    fontSize: 18,
    fontWeight: '900',
    letterSpacing: 3,
    textShadowColor: 'rgba(160,32,240,0.7)',
    textShadowOffset: { width: 0, height: 0 },
    textShadowRadius: 14,
  },
  topBarBadge: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 5,
    backgroundColor: COLORS.cardBg,
    borderWidth: 1,
    borderColor: COLORS.border,
    borderRadius: 20,
    paddingHorizontal: 10,
    paddingVertical: 5,
  },
  topBarBadgeText: {
    color: COLORS.cyan,
    fontSize: 11,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
  },

  // ── DISCOVER TAB
  discoverContainer: {
    flex: 1,
    paddingTop: 8,
  },
  profileCard: {
    marginHorizontal: 14,
    backgroundColor: COLORS.bg2,
    borderWidth: 1,
    borderColor: COLORS.border,
    borderRadius: 20,
    overflow: 'hidden',
  },
  avatarRing: {
    width: 90,
    height: 90,
    borderRadius: 45,
    borderWidth: 1.5,
    borderColor: COLORS.neon2,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: 'rgba(160,32,240,0.1)',
    alignSelf: 'center',
    marginTop: 28,
    marginBottom: 14,
    shadowColor: COLORS.neon2,
    shadowOffset: { width: 0, height: 0 },
    shadowOpacity: 0.6,
    shadowRadius: 12,
    elevation: 8,
  },
  avatarInitial: {
    color: COLORS.neon3,
    fontSize: 32,
    fontWeight: '800',
  },
  profileInfo: {
    padding: 14,
    paddingTop: 0,
  },
  profileNameRow: {
    flexDirection: 'row',
    alignItems: 'baseline',
    gap: 8,
    marginBottom: 4,
  },
  profileName: {
    color: '#fff',
    fontSize: 20,
    fontWeight: '800',
    letterSpacing: 1,
  },
  profileAge: {
    color: COLORS.muted,
    fontSize: 13,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
  },
  profileLocRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 5,
    marginBottom: 7,
  },
  locDot: {
    width: 5,
    height: 5,
    borderRadius: 3,
    backgroundColor: COLORS.cyan,
  },
  profileLoc: {
    color: COLORS.cyan,
    fontSize: 10,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    letterSpacing: 1.5,
  },
  profileBio: {
    color: 'rgba(230,215,255,0.74)',
    fontSize: 13,
    lineHeight: 20,
    marginBottom: 10,
  },
  profileTags: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 6,
    marginBottom: 6,
  },
  profileTag: {
    paddingHorizontal: 8,
    paddingVertical: 4,
    borderWidth: 1,
    borderColor: 'rgba(160,32,240,0.38)',
    borderRadius: 6,
    backgroundColor: 'rgba(160,32,240,0.09)',
  },
  profileTagText: {
    color: COLORS.neon3,
    fontSize: 10,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
  },
  emptyCard: {
    marginHorizontal: 14,
    backgroundColor: COLORS.bg2,
    borderWidth: 1,
    borderColor: COLORS.border,
    borderRadius: 20,
    height: 280,
    alignItems: 'center',
    justifyContent: 'center',
    padding: 24,
  },
  emptyCardTitle: {
    color: '#fff',
    fontSize: 20,
    fontWeight: '800',
    letterSpacing: 2,
    marginBottom: 10,
  },
  emptyCardSub: {
    color: COLORS.muted,
    fontSize: 13,
    textAlign: 'center',
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    lineHeight: 22,
  },
  emptyText: {
    color: COLORS.muted,
    fontSize: 12,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    letterSpacing: 1,
    paddingVertical: 8,
  },
  actionRow: {
    flexDirection: 'row',
    justifyContent: 'center',
    alignItems: 'center',
    gap: 16,
    paddingVertical: 14,
  },
  actionBtnNo: {
    width: 52,
    height: 52,
    borderRadius: 8,
    borderWidth: 1.5,
    borderColor: 'rgba(255,0,144,0.4)',
    backgroundColor: 'rgba(255,0,144,0.07)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  actionBtnNoText: { color: COLORS.pink, fontSize: 20 },
  actionBtnYes: {
    width: 64,
    height: 64,
    borderRadius: 10,
    borderWidth: 1.5,
    borderColor: 'rgba(160,32,240,0.5)',
    backgroundColor: 'rgba(160,32,240,0.12)',
    alignItems: 'center',
    justifyContent: 'center',
    shadowColor: COLORS.neon,
    shadowOffset: { width: 0, height: 0 },
    shadowOpacity: 0.5,
    shadowRadius: 10,
    elevation: 6,
  },
  actionBtnYesText: { color: COLORS.neon3, fontSize: 26 },
  actionBtnSup: {
    width: 48,
    height: 48,
    borderRadius: 8,
    borderWidth: 1.5,
    borderColor: 'rgba(0,229,255,0.32)',
    backgroundColor: 'rgba(0,229,255,0.06)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  actionBtnSupText: { color: COLORS.cyan, fontSize: 18 },
  filterRow: {
    maxHeight: 44,
    marginBottom: 4,
  },
  filterPill: {
    paddingHorizontal: 12,
    paddingVertical: 6,
    borderRadius: 20,
    borderWidth: 1,
    borderColor: COLORS.border,
    backgroundColor: 'rgba(160,32,240,0.05)',
  },
  filterPillText: {
    color: COLORS.muted,
    fontSize: 10,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    letterSpacing: 1,
  },

  // ── PINGS / MATCHES
  sectionLabel: {
    color: COLORS.muted,
    fontSize: 10,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    letterSpacing: 2,
    marginBottom: 10,
    marginTop: 4,
  },
  matchBubble: {
    alignItems: 'center',
    gap: 6,
    width: 62,
  },
  matchAvatarWrap: {
    width: 56,
    height: 56,
    borderRadius: 10,
    borderWidth: 1.5,
    borderColor: COLORS.neon2,
    backgroundColor: 'rgba(160,32,240,0.1)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  matchAvatarText: { color: COLORS.neon3, fontSize: 18, fontWeight: '800' },
  matchBubbleName: {
    color: COLORS.muted,
    fontSize: 9,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
  },
  threadRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingVertical: 10,
    borderWidth: 1,
    borderColor: 'transparent',
    borderRadius: 12,
    paddingHorizontal: 4,
    marginBottom: 4,
  },
  threadAvatar: {
    width: 46,
    height: 46,
    borderRadius: 8,
    borderWidth: 1,
    borderColor: COLORS.border,
    backgroundColor: 'rgba(160,32,240,0.1)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  threadAvatarText: { color: COLORS.neon3, fontSize: 16, fontWeight: '800' },
  threadName: {
    color: '#fff',
    fontSize: 13,
    fontWeight: '700',
    letterSpacing: 0.5,
    marginBottom: 2,
  },
  threadPreview: {
    color: COLORS.muted,
    fontSize: 11,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
  },
  unreadDot: {
    width: 8,
    height: 8,
    borderRadius: 4,
    backgroundColor: COLORS.neon2,
  },

  // ── CHAT
  chatHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 11,
    paddingHorizontal: 14,
    paddingVertical: 10,
    borderBottomWidth: 1,
    borderBottomColor: 'rgba(160,32,240,0.18)',
  },
  chatAvatar: {
    width: 36,
    height: 36,
    borderRadius: 8,
    borderWidth: 1.5,
    borderColor: COLORS.neon2,
    backgroundColor: 'rgba(160,32,240,0.1)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  chatAvatarText: { color: COLORS.neon3, fontSize: 14, fontWeight: '800' },
  chatName: {
    color: '#fff',
    fontSize: 14,
    fontWeight: '700',
    letterSpacing: 0.5,
  },
  chatStatus: {
    color: COLORS.neon2,
    fontSize: 9,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    letterSpacing: 1.5,
    marginTop: 1,
  },
  chatLocTag: {
    borderWidth: 1,
    borderColor: 'rgba(0,229,255,0.3)',
    borderRadius: 6,
    paddingHorizontal: 8,
    paddingVertical: 4,
  },
  chatLocTagText: {
    color: COLORS.cyan,
    fontSize: 9,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    letterSpacing: 1,
  },
  matchBanner: {
    marginHorizontal: 13,
    marginTop: 8,
    marginBottom: 2,
    padding: 10,
    borderWidth: 1,
    borderColor: COLORS.border2,
    borderRadius: 12,
    backgroundColor: 'rgba(160,32,240,0.07)',
  },
  matchBannerTitle: {
    color: '#fff',
    fontSize: 11,
    fontWeight: '700',
    letterSpacing: 1,
    marginBottom: 2,
    fontFamily: Platform.OS === 'ios' ? 'System' : 'sans-serif-condensed',
  },
  matchBannerSub: {
    color: COLORS.muted,
    fontSize: 10,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    letterSpacing: 0.5,
  },
  msgRow: {
    maxWidth: '78%',
    marginBottom: 2,
  },
  msgRowMe: { alignSelf: 'flex-end', alignItems: 'flex-end' },
  msgRowThem: { alignSelf: 'flex-start', alignItems: 'flex-start' },
  msgBubble: {
    paddingHorizontal: 13,
    paddingVertical: 9,
    borderRadius: 14,
  },
  msgBubbleMe: {
    backgroundColor: COLORS.neon,
    borderBottomRightRadius: 4,
  },
  msgBubbleThem: {
    backgroundColor: 'rgba(160,32,240,0.12)',
    borderWidth: 1,
    borderColor: 'rgba(160,32,240,0.24)',
    borderBottomLeftRadius: 4,
  },
  msgText: {
    color: COLORS.text,
    fontSize: 14,
    lineHeight: 20,
  },
  msgTime: {
    color: COLORS.muted,
    fontSize: 9,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    marginTop: 2,
    marginHorizontal: 4,
  },
  quickReply: {
    paddingHorizontal: 12,
    paddingVertical: 7,
    borderWidth: 1,
    borderColor: COLORS.border,
    borderRadius: 16,
    backgroundColor: 'rgba(160,32,240,0.06)',
  },
  quickReplyText: {
    color: COLORS.neon3,
    fontSize: 10,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
  },
  chatInputRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    paddingHorizontal: 13,
    paddingVertical: 10,
    borderTopWidth: 1,
    borderTopColor: 'rgba(160,32,240,0.15)',
  },
  chatInput: {
    flex: 1,
    backgroundColor: 'rgba(160,32,240,0.05)',
    borderRadius: 12,
    paddingHorizontal: 13,
    paddingVertical: 10,
    color: COLORS.text,
    fontSize: 13,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  sendBtn: {
    width: 38,
    height: 38,
    borderRadius: 10,
    backgroundColor: COLORS.neon,
    alignItems: 'center',
    justifyContent: 'center',
  },
  sendBtnText: { color: '#fff', fontSize: 16, fontWeight: '700' },

  // ── PROFILE TAB
  profileTabHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 16,
    marginBottom: 20,
  },
  profileTabAvatar: {
    width: 72,
    height: 72,
    borderRadius: 12,
    borderWidth: 1.5,
    borderColor: COLORS.neon2,
    backgroundColor: 'rgba(160,32,240,0.12)',
    alignItems: 'center',
    justifyContent: 'center',
    shadowColor: COLORS.neon2,
    shadowOffset: { width: 0, height: 0 },
    shadowOpacity: 0.6,
    shadowRadius: 10,
    elevation: 6,
  },
  profileTabAvatarText: { color: COLORS.neon3, fontSize: 30, fontWeight: '800' },
  profileTabName: {
    color: '#fff',
    fontSize: 20,
    fontWeight: '800',
    letterSpacing: 1,
    marginBottom: 3,
  },
  profileTabMeta: {
    color: COLORS.muted,
    fontSize: 10,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    letterSpacing: 1,
    marginBottom: 7,
  },
  profileTabBadges: {
    flexDirection: 'row',
    gap: 7,
  },
  badgeOnline: {
    paddingHorizontal: 8,
    paddingVertical: 3,
    borderWidth: 1,
    borderColor: 'rgba(0,255,136,0.3)',
    borderRadius: 6,
  },
  badgeOnlineText: {
    color: COLORS.green,
    fontSize: 9,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
  },
  badgeFloor: {
    paddingHorizontal: 8,
    paddingVertical: 3,
    borderWidth: 1,
    borderColor: COLORS.border,
    borderRadius: 6,
  },
  badgeFloorText: {
    color: COLORS.muted,
    fontSize: 9,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
  },
  statsRow: {
    flexDirection: 'row',
    gap: 10,
    marginBottom: 20,
  },
  statCard: {
    flex: 1,
    backgroundColor: COLORS.cardBg,
    borderWidth: 1,
    borderColor: COLORS.border,
    borderRadius: 12,
    paddingVertical: 12,
    alignItems: 'center',
  },
  statNumber: {
    color: COLORS.neon3,
    fontSize: 22,
    fontWeight: '800',
    marginBottom: 3,
  },
  statLabel: {
    color: COLORS.muted,
    fontSize: 9,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    letterSpacing: 1,
  },
  settingsCard: {
    backgroundColor: COLORS.cardBg,
    borderWidth: 1,
    borderColor: COLORS.border,
    borderRadius: 14,
    padding: 16,
  },
  settingRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingVertical: 10,
    borderTopWidth: 1,
    borderTopColor: 'rgba(160,32,240,0.08)',
  },
  settingLabel: {
    color: COLORS.text,
    fontSize: 14,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    letterSpacing: 0.5,
  },
  toggle: {
    width: 38,
    height: 20,
    borderRadius: 10,
    backgroundColor: 'rgba(160,32,240,0.18)',
    borderWidth: 1,
    borderColor: COLORS.border,
    justifyContent: 'center',
    paddingHorizontal: 2,
  },
  toggleOn: {
    backgroundColor: COLORS.neon,
    borderColor: COLORS.neon2,
  },
  toggleThumb: {
    width: 14,
    height: 14,
    borderRadius: 7,
    backgroundColor: COLORS.muted,
  },
  toggleThumbOn: {
    backgroundColor: '#fff',
    alignSelf: 'flex-end',
  },

  // ── BOTTOM NAV
  bottomNav: {
    flexDirection: 'row',
    borderTopWidth: 1,
    borderTopColor: 'rgba(160,32,240,0.22)',
    backgroundColor: 'rgba(2,0,8,0.98)',
  },
  navTab: {
    flex: 1,
    alignItems: 'center',
    paddingVertical: 10,
    gap: 3,
  },
  navTabIcon: {
    fontSize: 18,
    color: 'rgba(160,110,220,0.4)',
  },
  navTabIconActive: {
    color: COLORS.neon2,
  },
  navTabLabel: {
    fontSize: 8,
    fontFamily: Platform.OS === 'ios' ? 'Courier' : 'monospace',
    letterSpacing: 1,
    color: 'rgba(160,110,220,0.4)',
  },
  navTabLabelActive: {
    color: COLORS.neon2,
  },
});
