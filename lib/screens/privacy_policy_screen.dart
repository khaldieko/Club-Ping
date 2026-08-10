import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../painters/club_painters.dart';
import '../theme/app_theme.dart';

// ─────────────────────────────────────────────────────────
//  CLUBPING PRIVACY POLICY SCREEN
//  Adapted for a proximity-based dating app (nightclub context)
// ─────────────────────────────────────────────────────────

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedClubBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_rounded,
                color: AppColors.t2, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Privacy Policy',
            style: GoogleFonts.nunito(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.t1,
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 40),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            _updated('Last updated: May 5, 2026'),
            const SizedBox(height: 24),

            _section(
              'Who We Are',
              'ClubPing is a proximity-based social discovery and dating app. We connect people who are physically in the same nightclub or venue at the same time. The app is operated by ClubPing, Inc. (referred to in this policy as "we", "us", or "our").\n\nThis Privacy Policy covers what information we collect when you use ClubPing, why we collect it, how we use it, and what choices you have.',
            ),

            _section(
              'Information We Collect',
              'Here is what we collect when you use ClubPing:',
              bullets: [
                _bullet('Profile information',
                    'Your name, age, gender, sexual orientation, email address, phone number, and the profile photo you upload when signing up.'),
                _bullet('Location data',
                    'Your real-time position within a venue. This is the core feature of the app and is only active while you are checked into a club.'),
                _bullet('Usage data',
                    'Things like which profiles you view, pings you send, matches you make, and messages you exchange inside the app.'),
                _bullet('Device information',
                    'Basic technical details such as your device type, operating system, and app version.'),
                _bullet('Messages',
                    'The conversations you have with your matches inside ClubPing.'),
              ],
            ),

            _section(
              'How We Use Your Information',
              'We use your information for the following purposes:',
              bullets: [
                _bullet('Proximity matching',
                    'Showing you other ClubPing users who are physically in the same venue as you right now.'),
                _bullet('Personalising your experience',
                    'Surfacing profiles that are more likely to match your preferences and interests.'),
                _bullet('Verifying your account',
                    'Sending phone and email verification codes so we know the account belongs to you.'),
                _bullet('Keeping the app safe',
                    'Detecting and removing fraud, harassment, and any behaviour that violates our community rules.'),
                _bullet('Improving the app',
                    'Looking at anonymised, aggregated usage patterns to understand what works and what needs fixing.'),
                _bullet('Sending you updates',
                    'Letting you know about new matches, pings, messages, and anything important related to your account.'),
              ],
            ),

            _section(
              'Location Data',
              'Location is what makes ClubPing work, so we want to be completely upfront about how we handle it.\n\nWe only collect your precise location when you are actively checked into a venue. Outside of that, we are not tracking you. We use your location purely to figure out which club you are in, nothing more. Other users see a general description of where you are in the venue, something like "near the bar" or "on the dance floor", not your actual GPS coordinates. Once you leave a venue or end your session, your location data is removed from our servers within 24 hours. If you turn off location access in your phone settings, ClubPing will not be able to function as intended.',
            ),

            _section(
              'Your Profile Photo',
              'The photo you upload when signing up is your profile picture. It is the only image other users see of you on the Discover tab and inside the club. You can update it anytime by going to Settings and editing your profile.\n\nYour photo is stored securely and is only visible to other ClubPing users who are in the same venue as you at the same time.',
            ),

            _section(
              'Sensitive Information',
              'When you sign up, we ask for certain details that may be considered sensitive, including your sexual orientation and gender identity. A few things to know about this:\n\nSharing this information is completely optional. You also decide whether it shows on your profile or stays private. We do not sell it or share it with advertisers. We use it only to help surface more relevant matches and to make sure your profile is shown to people who are actually compatible with you.',
            ),

            _section(
              'Sharing Your Information',
              'We do not sell your personal data. There are only a few situations where we share your information with others:',
              bullets: [
                _bullet('With other users',
                    'Your name, age, photo, bio, and vibe tags are shown to other ClubPing users who are in the same venue as you.'),
                _bullet('With service providers',
                    'We work with trusted vendors for things like cloud hosting, push notifications, and analytics. They only process your data on our behalf and are bound by strict agreements.'),
                _bullet('When the law requires it',
                    'If we are legally required to share information, such as through a court order, we will comply and notify you where we are permitted to do so.'),
                _bullet('In a business transfer',
                    'If ClubPing is ever acquired or merges with another company, your data would transfer to the new entity under the same privacy protections.'),
              ],
            ),

            _section(
              'Your Rights',
              'Depending on where you live, you may have some or all of the following rights when it comes to your personal data:',
              bullets: [
                _bullet('Access',
                    'You can ask us to send you a copy of the personal data we hold about you.'),
                _bullet('Correction',
                    'You can ask us to fix anything that is inaccurate.'),
                _bullet('Deletion',
                    'You can ask us to delete your account and everything tied to it. Just go to Settings, then Account, then Delete Account.'),
                _bullet('Portability',
                    'You can request your data in a format that is easy to download and use elsewhere.'),
                _bullet('Withdraw consent',
                    'If you gave us permission to use your data for something optional, you can take that back at any time.'),
                _bullet('Object',
                    'You can object to certain uses of your data, including any direct marketing.'),
              ],
            ),

            _section(
              'Data Retention',
              'We keep your data for as long as your account is active or for as long as we need it to provide our services.\n\nIf you decide to delete your account, your profile and messages are taken down immediately. Backup copies may stick around for up to 90 days before they are fully removed from our systems. Any anonymised analytics data, which cannot be linked back to you, may be kept longer as it helps us improve the app.',
            ),

            _section(
              'Security',
              'We put a lot of effort into keeping your data safe. We use end-to-end encryption for messages between matched users and TLS encryption for all data sent between your device and our servers. We run regular security audits and only authorised team members can access personal data.\n\nThat said, no system is perfect. If you ever think your account has been compromised, please reach out to us right away at privacy@clubping.app.',
            ),

            _section(
              'Under 18s',
              'ClubPing is for adults only. You must be 18 or older to use the app. If we find out someone under 18 has an account, we close it immediately and delete all associated data. If you think a minor is using ClubPing, please let us know at privacy@clubping.app.',
            ),

            _section(
              'Updates to This Policy',
              'We may update this policy as the app evolves. When we make meaningful changes, we will let you know through the app or by email at least 30 days in advance. Continuing to use ClubPing after those changes take effect means you are okay with the updated policy.',
            ),

            _section(
              'Get in Touch',
              'Got questions about your privacy or how we handle your data? We are happy to help.\n\nClubPing Privacy Team\nEmail: privacy@clubping.app\nAddress: ClubPing, Inc., 123 Club Street, New York, NY 10001, USA\n\nIf you feel your concerns have not been addressed, you also have the right to file a complaint with your local data protection authority.',
            ),
          ]),
        ),
      ),
    );
  }

  Widget _updated(String text) => Text(
        text,
        style: GoogleFonts.nunito(fontSize: 12, color: AppColors.t3),
      );

  Widget _section(String heading, String body,
      {List<Widget> bullets = const []}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 28),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          // Heading with cyan left bar accent
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 3,
              height: 20,
              margin: const EdgeInsets.only(right: 10, top: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.cyan, AppColors.violet],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Text(
                heading,
                style: GoogleFonts.nunito(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.t1,
                  shadows: neonTextGlow(AppColors.cyan, intensity: 0.2),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          if (body.isNotEmpty)
            Text(
              body,
              style: GoogleFonts.nunito(
                  fontSize: 14, color: AppColors.t2, height: 1.65),
            ),
          if (bullets.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...bullets,
          ],
        ]),
      );

  Widget _bullet(String term, String description) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 6, right: 10),
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.cyan.withValues(alpha: 0.7),
              ),
            ),
          ),
          Expanded(
            child: RichText(
              text: TextSpan(children: [
                TextSpan(
                  text: '$term\n',
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.t1,
                    height: 1.6,
                  ),
                ),
                TextSpan(
                  text: description,
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    color: AppColors.t2,
                    height: 1.6,
                  ),
                ),
              ]),
            ),
          ),
        ]),
      );
}
