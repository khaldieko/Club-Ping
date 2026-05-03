import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';

// ─────────────────────────────────────────────────────────
//  DATA & PRIVACY SCREEN
// ─────────────────────────────────────────────────────────
class DataPrivacyScreen extends StatelessWidget {
  final bool isHeat;
  const DataPrivacyScreen({super.key, this.isHeat = false});

  static const _heatAccent = Color(0xFFFF3A1A);

  @override
  Widget build(BuildContext context) {
    final accentColor = isHeat ? _heatAccent : AppColors.cyan;

    Widget body = Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded,
              color: isHeat ? _heatAccent : Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Data & Privacy',
          style: GoogleFonts.nunito(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            24, 8, 24, MediaQuery.of(context).padding.bottom + 40),
        children: [
          _SectionHeader('DATA & PRIVACY POLICY', accent: accentColor),
          const _LastUpdated('Last updated: May 2025'),
          const _Body(
            'ClubPing ("we", "us", or "our") is committed to protecting your '
            'personal information. This Data & Privacy Policy explains what data '
            'we collect, how we use it, your rights, and how we keep it safe. '
            'By using ClubPing you agree to the practices described here.',
          ),

          const _SectionTitle('1. Data Controller'),
          const _Body(
            'ClubPing Ltd is the data controller responsible for your personal '
            'data. All enquiries relating to data processing should be directed '
            'to: privacy@clubping.app',
          ),

          const _SectionTitle('2. Information We Collect'),
          const _Body(
            'Account & profile data — your name, date of birth, gender, '
            'photographs, bio, and personality/interest tags provided during '
            'registration or profile editing.\n\n'
            'Identity verification data — a copy of your government-issued photo '
            'ID and a selfie, processed exclusively by our third-party '
            'verification provider. Document images are deleted by the provider '
            'immediately after your verification result is returned; we store '
            'only a verification status flag, not the document itself.\n\n'
            'Location data — your approximate real-time location while the app '
            'is active at a participating venue. We store a venue-level location '
            'token, not a continuous GPS history. Precise coordinates are never '
            'displayed to other users.\n\n'
            'Communications data — messages sent through the in-app Ping '
            'chat system. Messages are stored to deliver the conversation and '
            'to enable safety investigations when reported.\n\n'
            'Usage & analytics data — feature interactions, swipe actions, '
            'session duration, and match events, used solely to improve the '
            'product.\n\n'
            'Device & technical data — device model, OS version, app version, '
            'push-notification token, and anonymised crash diagnostics.',
          ),

          const _SectionTitle('3. How We Use Your Data'),
          const _Body(
            '• Operate ClubPing and deliver all core features\n'
            '• Verify your identity before enabling messaging\n'
            '• Display your profile to nearby users at the same venue '
            '(only when Show on Radar is enabled)\n'
            '• Send push notifications about matches and messages (subject to '
            'your in-app notification preferences)\n'
            '• Detect, investigate, and prevent fraud, abuse, harassment, and '
            'safety violations\n'
            '• Analyse aggregate, anonymised usage trends to improve the product\n'
            '• Comply with applicable legal obligations\n'
            '• Enforce our Terms of Service',
          ),

          const _SectionTitle('4. Legal Bases for Processing (UK GDPR / GDPR)'),
          const _Body(
            'We process your personal data on one or more of the following '
            'legal bases:\n\n'
            'Contract performance — to provide the service you have signed up '
            'for, including account creation, matching, and messaging.\n\n'
            'Legitimate interests — fraud prevention, user safety, product '
            'improvement, and security monitoring, provided those interests are '
            'not overridden by your rights.\n\n'
            'Legal obligation — where we are required to process or retain data '
            'to comply with applicable law, including responses to lawful '
            'requests from law enforcement.\n\n'
            'Consent — for optional features such as marketing communications '
            'or analytics beyond core product improvement. You may withdraw '
            'consent at any time without affecting prior processing.',
          ),

          const _SectionTitle('5. Show on Radar & Discoverability'),
          const _Body(
            'When Show on Radar is enabled, your profile may be shown to other '
            'ClubPing users at the same venue in the Discover tab.\n\n'
            'When you disable Show on Radar:\n'
            '• You will no longer appear in other users\' Discover tab\n'
            '• You will not be able to see other users in your own Discover tab\n'
            '• Any active Ping sessions already in progress will continue '
            'uninterrupted until they naturally end\n\n'
            'Re-enabling Show on Radar restores full discoverability '
            'immediately.',
          ),

          const _SectionTitle('6. Data Sharing & Disclosure'),
          const _Body(
            'We do not sell, rent, or trade your personal data to third '
            'parties for their marketing purposes.\n\n'
            'We may share data with:\n\n'
            'Identity verification provider — solely to complete ID checks '
            'under a data processing agreement requiring deletion of document '
            'images after verification.\n\n'
            'Cloud infrastructure & hosting providers — for secure storage, '
            'database management, and content delivery, under strict '
            'confidentiality obligations.\n\n'
            'Safety & moderation tools — anonymised or pseudonymised data '
            'to detect abusive behaviour and enforce community standards.\n\n'
            'Legal authorities — when required by applicable law, court order, '
            'or to protect the safety of users or the general public.\n\n'
            'Business successors — in the event of a merger, acquisition, or '
            'asset sale, with advance notice to affected users and subject to '
            'the same privacy protections.\n\n'
            'ClubPing will never disclose your precise location, government ID '
            'images, or private messages to other users.',
          ),

          const _SectionTitle('7. Data Retention'),
          const _Body(
            'Active account data is retained for as long as your account '
            'remains open.\n\n'
            'When you delete your account, we permanently delete your profile, '
            'photos, messages, and all associated personal data within 30 days, '
            'subject to the exceptions below.\n\n'
            'We may retain certain data beyond 30 days where required by law '
            'or for legitimate safety purposes:\n'
            '• Records of verified safety reports and moderation actions may '
            'be kept for up to 7 years to protect users and meet legal '
            'obligations\n'
            '• Anonymised, aggregated analytics that cannot identify you are '
            'kept indefinitely for product research\n\n'
            'ID verification images are deleted by our provider immediately '
            'after the verification result is returned.',
          ),

          const _SectionTitle('8. Your Rights'),
          const _Body(
            'Depending on your jurisdiction you have the right to:\n\n'
            '• Access — request a copy of the personal data we hold about you\n'
            '• Rectification — correct inaccurate or incomplete data\n'
            '• Erasure — request deletion of your data ("right to be '
            'forgotten"), subject to legal retention requirements\n'
            '• Restriction — ask us to pause processing in certain circumstances\n'
            '• Portability — receive your data in a structured, machine-readable '
            'format\n'
            '• Objection — object to processing based on legitimate interests\n'
            '• Withdraw consent — at any time for consent-based processing\n\n'
            'To exercise any of these rights, email privacy@clubping.app. '
            'We will acknowledge your request within 72 hours and respond in '
            'full within 30 days. We may need to verify your identity before '
            'fulfilling a request.',
          ),

          const _SectionTitle('9. Account Deletion'),
          const _Body(
            'You may permanently delete your ClubPing account at any time from '
            'Settings → Delete account. Deletion is irreversible. Once '
            'confirmed:\n\n'
            '• Your profile is immediately removed from all discovery and '
            'matching features\n'
            '• Your personal data is queued for permanent deletion from our '
            'databases within 30 days\n'
            '• Active Ping sessions are terminated\n'
            '• You will be signed out of all devices\n\n'
            'Retained data (e.g. safety reports) is handled as described in '
            'Section 7.',
          ),

          const _SectionTitle('10. Security'),
          const _Body(
            'We implement industry-standard security measures to protect your '
            'data:\n\n'
            '• TLS encryption for all data in transit\n'
            '• AES-256 encryption for data at rest\n'
            '• Role-based access controls limiting who within ClubPing can '
            'access personal data\n'
            '• Regular security assessments and penetration testing\n'
            '• Anomaly detection and rate limiting to prevent unauthorised '
            'access\n\n'
            'No system is entirely secure. You use ClubPing at your own risk '
            'and must never share your account credentials with anyone. If you '
            'suspect your account has been compromised, contact '
            'support@clubping.app immediately.',
          ),

          const _SectionTitle('11. Children\'s Privacy'),
          const _Body(
            'ClubPing is strictly for users aged 18 and over. We do not '
            'knowingly collect personal data from anyone under 18. If we '
            'become aware that a minor has created an account, we will '
            'immediately terminate the account and delete all associated data. '
            'If you believe a minor is using ClubPing, please report it to '
            'safety@clubping.app.',
          ),

          const _SectionTitle('12. International Data Transfers'),
          const _Body(
            'Your data may be processed on servers located outside your country '
            'of residence. Where data is transferred outside the UK or European '
            'Economic Area (EEA), we ensure appropriate safeguards are in place, '
            'including Standard Contractual Clauses (SCCs) approved by the '
            'relevant supervisory authority.',
          ),

          const _SectionTitle('13. Cookies & Analytics'),
          const _Body(
            'Our mobile app does not use browser cookies. We may use '
            'privacy-respecting analytics SDKs to understand aggregate usage '
            'patterns. These SDKs are configured to anonymise data and do not '
            'track you across third-party applications or websites.',
          ),

          const _SectionTitle('14. Limitation of Liability'),
          const _Body(
            'To the fullest extent permitted by applicable law, ClubPing Ltd, '
            'its founders, officers, employees, and agents shall not be liable '
            'for any indirect, incidental, special, consequential, exemplary, or '
            'punitive damages, including but not limited to loss of profits, '
            'data, goodwill, or other intangible losses, arising out of or in '
            'connection with:\n\n'
            '• Your use of or inability to use the service\n'
            '• Unauthorised access to or alteration of your data\n'
            '• Conduct or content of any third party on or through the service\n'
            '• Any other matter relating to the service\n\n'
            'Our total aggregate liability to you for any claim arising out of '
            'or relating to this Policy or the service shall not exceed the '
            'greater of (a) £100 GBP or (b) the amount you paid us in the '
            '12 months preceding the claim.',
          ),

          const _SectionTitle('15. Indemnification'),
          const _Body(
            'You agree to defend, indemnify, and hold harmless ClubPing Ltd, '
            'its founders, directors, officers, employees, and agents from and '
            'against any claims, liabilities, damages, judgements, awards, '
            'losses, costs, or expenses (including reasonable legal fees) arising '
            'out of or relating to your violation of these policies, your use of '
            'the service, or your violation of any third-party rights.',
          ),

          const _SectionTitle('16. Changes to This Policy'),
          const _Body(
            'We may update this Policy from time to time. Where changes are '
            'material, we will notify you via in-app notification at least '
            '14 days before the changes take effect. Your continued use of '
            'ClubPing after that date constitutes acceptance of the updated '
            'Policy. If you do not agree with the changes, you must stop using '
            'the service and may delete your account.',
          ),

          const _SectionTitle('17. Governing Law'),
          const _Body(
            'This Policy is governed by and construed in accordance with the '
            'laws of England and Wales. Any disputes arising from this Policy '
            'shall be subject to the exclusive jurisdiction of the courts of '
            'England and Wales, without prejudice to any mandatory consumer '
            'protection rights under applicable local law.\n\n'
            'For users located in the United States, the following additional '
            'terms apply:\n\n'
            'Arbitration — Any dispute, claim, or controversy arising out of or '
            'relating to this Policy or your use of ClubPing shall be resolved '
            'by binding individual arbitration under the rules of the American '
            'Arbitration Association (AAA), and not in a court of law. You '
            'waive any right to a jury trial and any right to participate in a '
            'class action lawsuit or class-wide arbitration.\n\n'
            'Governing state law — To the extent that arbitration does not '
            'apply or a court action is permitted, such claims shall be governed '
            'by the laws of the State of Delaware, without regard to its '
            'conflict of law principles.\n\n'
            'CCPA (California users) — If you are a California resident, you '
            'have additional rights under the California Consumer Privacy Act '
            '(CCPA), including the right to know what personal information we '
            'collect, the right to delete it, the right to opt out of any sale '
            'of personal information (we do not sell personal information), and '
            'the right to non-discrimination for exercising these rights. To '
            'submit a CCPA request, contact privacy@clubping.app.\n\n'
            'COPPA — ClubPing does not knowingly collect personal information '
            'from children under 13. If you believe we have inadvertently '
            'collected such information, contact us immediately at '
            'privacy@clubping.app and we will delete it promptly.',
          ),

          const _SectionTitle('18. Contact Us'),
          const _Body(
            'For any data or privacy enquiries:\n\n'
            'ClubPing Ltd\n'
            'Email: privacy@clubping.app\n'
            'General support: support@clubping.app\n'
            'Safety reports: safety@clubping.app\n\n'
            'If you are located in the UK or EEA and believe we have '
            'mishandled your personal data, you have the right to lodge a '
            'complaint with your local supervisory authority. In the UK this '
            'is the Information Commissioner\'s Office (ICO): ico.org.uk.',
          ),

          const SizedBox(height: 8),
        ],
      ),
    );

    if (isHeat) {
      return Stack(children: [
        Container(decoration: const BoxDecoration(color: Color(0xFF120002))),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topCenter,
                radius: 1.2,
                colors: [
                  const Color(0xFFBB0A00).withValues(alpha: 0.35),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        body,
      ]);
    }

    return AnimatedClubBackground(showFullScene: false, child: body);
  }
}

// ── Local layout widgets ───────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String text;
  final Color accent;
  const _SectionHeader(this.text, {required this.accent});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 6),
        child: Text(
          text,
          style: GoogleFonts.nunito(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 4.0,
            color: accent.withValues(alpha: 0.90),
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
          style: GoogleFonts.nunito(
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
          style: GoogleFonts.nunito(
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
          style: GoogleFonts.nunito(
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.68),
            height: 1.65,
          ),
        ),
      );
}
