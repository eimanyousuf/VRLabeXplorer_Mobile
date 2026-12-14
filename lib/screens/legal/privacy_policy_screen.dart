import 'package:flutter/material.dart';

import '../../core/constants/legal_config.dart';
import '../../core/theme/app_text_styles.dart';
import 'legal_widgets.dart';

/// Privacy Policy — the same text as the website's `PrivacyPolicyPage.tsx`
/// (route /privacy-policy), covering the website and this app.
/// Public: reachable without signing in (from the Student Sign In screen).
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final email = emailSeg(context);
    final deleteLink = Seg(
      'Request Account Deletion',
      onTap: () => openDeleteAccount(context),
    );
    final deletePageLink = Seg(
      'account deletion page',
      onTap: () => openDeleteAccount(context),
    );

    return LegalScaffold(
      title: '${LEGAL.appName} Privacy Policy',
      children: [
        const LegalDevNotice(),
        LegalRichText([
          const Seg('Last updated: '),
          const Seg(LEGAL.lastUpdated, bold: true),
        ],
          style: AppTextStyles.bodySmall.copyWith(
            color: const Color(0xFF6B7280),
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 18),

        // 1
        const LegalH2('1. Who we are', first: true),
        LegalP.text(
          '${LEGAL.appName} (also written “VR LabeXplorer” on our website) is '
              'a virtual science-laboratory learning platform for Class 9 '
              'Physics, Chemistry and Biology practicals. It consists of this '
              'website (the Student, Teacher, Organization and Admin portals) '
              'and the ${LEGAL.appName} mobile app. Students create their '
              'account on the Student Portal website and then sign in to the '
              'mobile app with the same account. This policy covers both.',
        ),
        LegalP([
          const Seg(
            'The platform is operated by ${LEGAL.operatorName}. For any '
                'privacy question you can contact us at ',
          ),
          email,
          const Seg('.'),
        ]),

        // 2
        const LegalH2('2. Information we collect'),
        const LegalList([
          [
            Seg('Account details:', bold: true),
            Seg(
              ' your full name, email address and password. Your password is '
                  'handled by Firebase Authentication (a Google service). It is '
                  'never stored in our own database and we cannot see it. If '
                  'you choose “Sign in with Google”, we receive your name, '
                  'email address and profile picture from Google.',
            ),
          ],
          [
            Seg('Profile details:', bold: true),
            Seg(
              ' your role (student, teacher, organization or admin), roll '
                  'number, class or section (for example 9-A), board, the name '
                  'of your school or organization, your profile-picture link, '
                  'and the date your account was created.',
            ),
          ],
          [
            Seg('Learning records:', bold: true),
            Seg(
              ' practicals assigned to you and their status, marks, results '
                  'from virtual lab (VR) practicals (score, stars, whether '
                  'completed), quiz answers and scores, and activity events '
                  'such as “practical started” or “completed” with the time.',
            ),
          ],
          [
            Seg('AI Lab Assistant messages:', bold: true),
            Seg(' the questions you type to the chatbot.'),
          ],
          [
            Seg('Information entered by your school:', bold: true),
            Seg(
              ' if your school (organization) creates your account, it '
                  'provides your name, email, section and a starting password. '
                  'For teacher accounts, the organization may also enter '
                  'professional and contact details such as phone number, '
                  'CNIC, address and qualifications.',
            ),
          ],
          [
            Seg('Technical information:', bold: true),
            Seg(
              ' our hosting providers automatically process standard '
                  'connection information (such as IP address and browser '
                  'type) to deliver pages and keep the service secure.',
            ),
          ],
        ]),
        LegalP.text('We do not ask for payment information.'),

        // 3
        const LegalH2('3. How registration and login work'),
        LegalP.text(
          'A student creates an account on the Student Portal website using a '
              'full name, an email address and a password (or Google sign-in). '
              'The mobile app signs in to that same account. Accounts can also '
              'be created by a school (organization) administrator for its own '
              'students and teachers.',
        ),

        // 4
        const LegalH2('4. Why we use your information'),
        const LegalList([
          [Seg('To create your account and let you sign in securely.')],
          [
            Seg(
              'To show you the practicals, virtual labs, quizzes and '
                  'dashboards assigned to you.',
            ),
          ],
          [
            Seg(
              'To record your marks, results and progress so you and your '
                  'teachers can see them.',
            ),
          ],
          [
            Seg(
              'To let teachers and school administrators manage classes and '
                  'monitor progress.',
            ),
          ],
          [
            Seg(
              'To answer your science questions through the AI Lab Assistant '
                  'and to translate practical content into Urdu.',
            ),
          ],
          [
            Seg(
              'To keep the service working, secure and free from misuse, and '
                  'to handle account and deletion requests.',
            ),
          ],
        ]),

        // 5
        const LegalH2('5. Who can see or process your information'),
        const LegalList([
          [
            Seg('Your teachers and school:', bold: true),
            Seg(
              ' teachers and organization administrators can see your name, '
                  'email, section, roll number, assigned practicals, marks, '
                  'results and progress.',
            ),
          ],
          [
            Seg('Platform administrators', bold: true),
            Seg(
              ' can see account and progress information in order to run the '
                  'service and handle requests.',
            ),
          ],
          [
            Seg('Google Firebase', bold: true),
            Seg(
              ' (Authentication, Cloud Firestore database and Hosting) '
                  'stores account and learning data and serves the website.',
            ),
          ],
          [
            Seg('Vercel', bold: true),
            Seg(
              ' hosts the service that powers the AI chatbot and Urdu '
                  'translation.',
            ),
          ],
          [
            Seg('AI Lab Assistant and Urdu translation:', bold: true),
            Seg(
              " Our AI Lab Assistant currently uses Google's Gemini API Free "
                  "Tier to answer students' educational questions. When "
                  'students use the chatbot, their questions and relevant '
                  'recent conversation messages are sent to Google Gemini for '
                  "processing. Under Google's Free Tier terms, Google may also "
                  'use submitted content and generated responses to improve '
                  'its products and AI technologies. Human reviewers may '
                  'review some of this content. Students should not enter '
                  'personal, sensitive, or confidential information into the '
                  'chatbot. Practical text submitted for AI-powered Urdu '
                  'translation may also be sent to the AI provider if that '
                  'feature uses the same service.',
            ),
          ],
          [
            Seg('ui-avatars.com', bold: true),
            Seg(
              ' draws the initials-style profile picture. Your name is '
                  'included in the web address used to create that image.',
            ),
          ],
          [
            Seg('Google', bold: true),
            Seg(', only if you choose “Sign in with Google”.'),
          ],
        ]),
        LegalP.text(
          'We do not sell your personal information and we do not use it for '
              'advertising. We share it only as described above, or if the law '
              'requires it.',
        ),

        // 6
        const LegalH2('6. How we protect your information'),
        const LegalList([
          [Seg('The website is served over HTTPS.')],
          [
            Seg(
              'Passwords are managed by Firebase Authentication and are never '
                  'shown to us.',
            ),
          ],
          [
            Seg(
              'Each person only sees the portal for their own role (student, '
                  'teacher, organization or admin), and access to the database '
                  'is restricted to signed-in users.',
            ),
          ],
        ]),
        LegalP.text(
          'No online service is perfectly secure, so we cannot guarantee '
              'absolute security.',
        ),

        // 7
        const LegalH2('7. How long we keep information, and deletion'),
        LegalP.text(
          'We keep your information while your account is active and needed '
              'for teaching and learning.',
        ),
        LegalP([
          const Seg('You can ask us to delete your account at any time on our '),
          deleteLink,
          Seg(
            ' page (no sign-in needed). We first confirm that the request '
                'really comes from you by contacting the email address '
                'registered on the account — we never ask for your password. '
                'After that, an administrator deletes your login, your profile '
                'and the learning records linked to you (assigned practicals, '
                'marks and results, quiz records, activity logs, and '
                'notification or support records tied to your email address). '
                'We aim to finish within ${LEGAL.deletionTargetDays} days of '
                'confirming your request.',
          ),
        ]),
        LegalP.text(
          'Temporary technical copies (for example provider backups or logs) '
              'may remain until they expire in their normal cycle. If we are '
              'ever required to keep something for a legal reason, we will '
              'tell you what we keep, why, and for how long. Suspending or '
              'disabling an account is not deletion — we delete the account '
              'itself.',
        ),

        // 8
        const LegalH2('8. Your choices'),
        const LegalList([
          [Seg('Ask us to delete your account and data (see above).')],
          [
            Seg(
              'Ask us to correct information that is wrong — contact us or '
                  'your school.',
            ),
          ],
          [Seg('Ask us what information we hold about you.')],
        ]),

        // 9
        const LegalH2('9. Children and students'),
        LegalP.text(
          '${LEGAL.appName} is made for Class 9 school students, many of whom '
              'are under 18. Accounts are often created by their school. A '
              'parent or guardian may contact us at any time to ask questions '
              'about a child’s information or to request deletion. We only '
              'collect what is needed to provide the learning features '
              'described above.',
        ),

        // 10
        const LegalH2('10. Changes to this policy'),
        LegalP.text(
          'If we change how we handle information, we will update this page '
              'and the “Last updated” date above.',
        ),

        // 11
        const LegalH2('11. Contact us'),
        LegalP([
          const Seg('Email: '),
          email,
          const Seg('. To request deletion of your account, use the '),
          deletePageLink,
          const Seg('.'),
        ]),
      ],
    );
  }
}
