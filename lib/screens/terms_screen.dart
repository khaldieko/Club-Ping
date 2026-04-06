import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      showFullScene: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_rounded,
                color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Terms & Privacy',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          centerTitle: true,
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            24, 8, 24, MediaQuery.of(context).padding.bottom + 32),
          children: const [
            _SectionHeader('TERMS OF SERVICE'),
            _LastUpdated('Last updated: April 2025'),
            _Body(
              'Welcome to ClubPing. By downloading, accessing, or using our '
              'app, you agree to be bound by these Terms of Service and our '
              'Privacy Policy. Please read them carefully. If you do not agree, '
              'do not use ClubPing.',
            ),

            _SectionTitle('1. Eligibility'),
            _Body(
              'You must be at least 18 years old to use ClubPing. By creating '
              'an account you confirm that you are 18 or older. We reserve the '
              'right to terminate any account we have reason to believe belongs '
              'to a minor, and to report suspected underage use to relevant '
              'authorities.',
            ),

            _SectionTitle('2. Identity Verification'),
            _Body(
              'Before you can send or receive messages on ClubPing, you are '
              'required to verify your identity by submitting a government-issued '
              'photo ID (passport, driving licence, or national ID card). '
              'Verification is powered by a third-party provider and your '
              'document is never shared with other users.\n\n'
              'Impersonating another person or submitting fraudulent '
              'identification documents is a serious violation of these Terms '
              'and may result in immediate account termination, reporting to law '
              'enforcement, and civil or criminal liability.',
            ),

            _SectionTitle('3. Account Registration'),
            _Body(
              'You agree to provide accurate, current, and complete information '
              'when creating your account. You are responsible for maintaining '
              'the confidentiality of your login credentials. You must notify us '
              'immediately at support@clubping.app if you suspect unauthorised '
              'access to your account.\n\n'
              'One person may hold only one active ClubPing account. Creating '
              'duplicate or fake accounts is prohibited.',
            ),

            _SectionTitle('4. Proximity & Location Services'),
            _Body(
              'ClubPing is a proximity-based platform. Core features require '
              'you to share your approximate real-time location while you have '
              'the app open at a participating venue. Your precise GPS '
              'coordinates are never displayed to other users — only a '
              'human-readable proximity indicator (e.g. "12 m away") is shown.\n\n'
              'You may revoke location permissions at any time in your device '
              'settings, but doing so will disable discovery features.',
            ),

            _SectionTitle('5. User Conduct'),
            _Body(
              'You agree not to:\n'
              '• Harass, threaten, stalk, or intimidate other users\n'
              '• Share another person\'s private information without consent\n'
              '• Post or transmit sexually explicit, violent, or hateful content\n'
              '• Solicit money, promote commercial services, or spam other users\n'
              '• Use the platform to facilitate illegal activity of any kind\n'
              '• Attempt to reverse-engineer, scrape, or otherwise harm ClubPing\n'
              '• Circumvent bans or verification requirements\n\n'
              'Violations may result in immediate account suspension or '
              'permanent termination, at our sole discretion.',
            ),

            _SectionTitle('6. User Content'),
            _Body(
              'You retain ownership of the photos, messages, and other content '
              'you post on ClubPing. By posting content you grant us a '
              'non-exclusive, royalty-free, worldwide licence to store, display, '
              'and moderate that content solely for the purpose of operating the '
              'app. We do not sell your content to advertisers.',
            ),

            _SectionTitle('7. Safety'),
            _Body(
              'Always exercise caution when meeting people in person. ClubPing '
              'does not conduct criminal background checks beyond the identity '
              'verification step. We encourage users to:\n'
              '• Meet for the first time in public, well-lit locations\n'
              '• Tell a friend or family member where you are going\n'
              '• Trust your instincts — leave any situation that feels unsafe\n'
              '• Use the in-app block and report tools\n\n'
              'If you believe you are in immediate danger, contact local '
              'emergency services (999 / 112 / 911) immediately.',
            ),

            _SectionTitle('8. Reporting & Moderation'),
            _Body(
              'ClubPing provides in-app tools to block and report users. We '
              'review reports and may remove content or accounts that violate '
              'these Terms. We reserve the right to take action without notice '
              'and without disclosing the outcome to the reporter.',
            ),

            _SectionTitle('9. Disclaimer of Warranties'),
            _Body(
              'ClubPing is provided "as is" and "as available" without '
              'warranties of any kind, express or implied. We do not guarantee '
              'uninterrupted or error-free service.',
            ),

            _SectionTitle('10. Limitation of Liability'),
            _Body(
              'To the fullest extent permitted by law, ClubPing and its '
              'affiliates shall not be liable for any indirect, incidental, '
              'special, consequential, or punitive damages arising from your use '
              'of the app or from interactions with other users.',
            ),

            _SectionTitle('11. Changes to These Terms'),
            _Body(
              'We may update these Terms from time to time. Material changes '
              'will be notified via the app. Continued use after changes take '
              'effect constitutes acceptance of the revised Terms.',
            ),

            _SectionTitle('12. Governing Law'),
            _Body(
              'These Terms are governed by and construed in accordance with the '
              'laws of England and Wales. Any disputes shall be subject to the '
              'exclusive jurisdiction of the courts of England and Wales.',
            ),

            _Divider(),

            _SectionHeader('PRIVACY POLICY'),
            _LastUpdated('Last updated: April 2025'),
            _Body(
              'Your privacy matters to us. This Policy explains what personal '
              'data ClubPing collects, why we collect it, how we use it, and '
              'your rights in relation to that data.',
            ),

            _SectionTitle('1. Data We Collect'),
            _Body(
              'Profile data — name, age, gender, photos, bio, and personality '
              'tags you provide during signup.\n\n'
              'Identity verification data — images of your government-issued ID '
              'and a selfie, processed by our verification partner. These are '
              'not stored on our servers after verification is complete.\n\n'
              'Location data — real-time approximate location while the app is '
              'active at a venue. We store only a venue-level location, not '
              'continuous GPS history.\n\n'
              'Usage data — features you interact with, swipes, matches, and '
              'session metadata, used to improve the product.\n\n'
              'Device data — device model, OS version, and anonymised crash '
              'logs to support technical operations.',
            ),

            _SectionTitle('2. How We Use Your Data'),
            _Body(
              '• Operate and personalise the ClubPing experience\n'
              '• Verify your identity before enabling messaging\n'
              '• Show your profile to nearby users at the same venue\n'
              '• Send you notifications about matches and messages\n'
              '• Detect and prevent fraud, abuse, and safety violations\n'
              '• Improve our algorithms and product features\n'
              '• Comply with legal obligations',
            ),

            _SectionTitle('3. Legal Bases for Processing (GDPR)'),
            _Body(
              'We process your personal data on the following legal bases:\n'
              '• Contract — to provide the service you signed up for\n'
              '• Legitimate interests — fraud prevention, safety, and product '
              'improvement\n'
              '• Legal obligation — compliance with applicable laws\n'
              '• Consent — for optional features such as marketing communications',
            ),

            _SectionTitle('4. Sharing Your Data'),
            _Body(
              'We do not sell your personal data. We may share it with:\n\n'
              'Identity verification provider — solely to complete ID checks. '
              'The provider is contractually bound to delete document images '
              'after verification.\n\n'
              'Cloud infrastructure providers — for secure storage and delivery '
              'of app content.\n\n'
              'Law enforcement — when required by law or to protect the safety '
              'of users or the public.\n\n'
              'Successor entities — in the event of a merger or acquisition, '
              'with notice to you.',
            ),

            _SectionTitle('5. Data Retention'),
            _Body(
              'Your account data is retained for as long as your account is '
              'active. If you delete your account, we delete your personal data '
              'within 30 days, except where retention is required by law (e.g. '
              'records of safety reports may be kept for up to 7 years).\n\n'
              'ID verification images are deleted immediately after the '
              'verification result is returned by our provider.',
            ),

            _SectionTitle('6. Your Rights'),
            _Body(
              'Depending on your jurisdiction you may have the right to:\n'
              '• Access a copy of the personal data we hold about you\n'
              '• Correct inaccurate data\n'
              '• Request deletion of your data ("right to be forgotten")\n'
              '• Restrict or object to certain processing\n'
              '• Data portability\n'
              '• Withdraw consent at any time\n\n'
              'To exercise any of these rights, email us at '
              'privacy@clubping.app. We will respond within 30 days.',
            ),

            _SectionTitle('7. Security'),
            _Body(
              'We use industry-standard encryption (TLS in transit, AES-256 at '
              'rest) and access controls to protect your data. However, no '
              'system is completely secure; you use ClubPing at your own risk '
              'and should never share your login credentials.',
            ),

            _SectionTitle('8. Children\'s Privacy'),
            _Body(
              'ClubPing is not directed at anyone under 18. We do not knowingly '
              'collect data from minors. If we become aware that a minor has '
              'created an account, we will delete it promptly.',
            ),

            _SectionTitle('9. Cookies & Tracking'),
            _Body(
              'Our mobile app does not use browser cookies. We may use '
              'anonymised analytics SDKs to understand app usage patterns. '
              'These do not track you across third-party apps.',
            ),

            _SectionTitle('10. International Transfers'),
            _Body(
              'Your data may be processed on servers outside your country of '
              'residence. Where data is transferred outside the UK or EEA, we '
              'ensure appropriate safeguards are in place (e.g. Standard '
              'Contractual Clauses).',
            ),

            _SectionTitle('11. Contact Us'),
            _Body(
              'For privacy enquiries or to exercise your rights:\n\n'
              'ClubPing Ltd\n'
              'Email: privacy@clubping.app\n'
              'General support: support@clubping.app\n\n'
              'If you are in the UK or EEA and believe we have mishandled your '
              'data, you have the right to lodge a complaint with your local '
              'supervisory authority (e.g. the ICO in the UK).',
            ),

            SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ── Local layout widgets ───────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 6),
        child: Text(
          text,
          style: GoogleFonts.spaceGrotesk(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 4.0,
            color: AppColors.cyan.withValues(alpha: 0.90),
          ),
        ),
      );
}

class _LastUpdated extends StatelessWidget {
  final String text;
  const _LastUpdated(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          text,
          style: GoogleFonts.spaceGrotesk(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.35),
          ),
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 6),
        child: Text(
          text,
          style: GoogleFonts.spaceGrotesk(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      );
}

class _Body extends StatelessWidget {
  final String text;
  const _Body(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(
          text,
          style: GoogleFonts.spaceGrotesk(
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.68),
            height: 1.65,
          ),
        ),
      );
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Divider(
          color: Colors.white.withValues(alpha: 0.10),
          thickness: 1,
        ),
      );
}
