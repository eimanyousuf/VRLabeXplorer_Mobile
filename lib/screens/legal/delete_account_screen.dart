import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/legal_config.dart';
import '../../core/theme/app_text_styles.dart';
import '../../services/account_deletion_service.dart';
import 'legal_widgets.dart';

/// Request Account Deletion — the same page and workflow as the website's
/// `DeleteAccountPage.tsx` (route /delete-account). Public: it works
/// without signing in.
///
/// The form only stores a PENDING request in `deletionRequests`. Nothing is
/// deleted automatically: an administrator confirms ownership by contacting
/// the registered email first (the password is never requested), then
/// deletes the account from the website's Admin panel.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

enum _Status { idle, sending, done, error }

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final AccountDeletionService _service = AccountDeletionService();

  final TextEditingController _email = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _note = TextEditingController();

  bool _agree = false;
  _Status _status = _Status.idle;
  String _error = '';
  String _submittedEmail = '';

  @override
  void initState() {
    super.initState();

    // If the student happens to be signed in, pre-fill the email (still
    // editable) — website: onAuthStateChanged.
    final signedInEmail = FirebaseAuth.instance.currentUser?.email;
    if (signedInEmail != null && signedInEmail.isNotEmpty) {
      _email.text = signedInEmail;
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_status == _Status.sending) return;

    FocusScope.of(context).unfocus();
    setState(() => _error = '');

    if (!AccountDeletionService.isValidEmail(_email.text)) {
      setState(() {
        _error = 'Please enter the email address registered on your account.';
      });
      return;
    }

    if (!_agree) {
      setState(() {
        _error = 'Please tick the box to confirm you understand deletion is '
            'permanent.';
      });
      return;
    }

    if (await _service.isInCooldown()) {
      if (!mounted) return;
      setState(() {
        _error = 'Your request was just sent. Please wait a minute before '
            'sending another.';
      });
      return;
    }

    if (!mounted) return;
    setState(() => _status = _Status.sending);

    try {
      await _service.submitDeletionRequest(
        email: _email.text,
        name: _name.text,
        note: _note.text,
      );

      if (!mounted) return;
      setState(() {
        _submittedEmail = _email.text.trim().toLowerCase();
        _status = _Status.done;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = _Status.error;
        _error = "We couldn't send your request. Please try again, or email "
            'us at ${LEGAL.privacyEmail}.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = emailSeg(context);

    return LegalScaffold(
      title: '${LEGAL.appName} — Request Account Deletion',
      children: [
        const LegalDevNotice(),
        LegalP([
          const Seg('Use this page to ask us to permanently delete your '),
          const Seg(LEGAL.appName, bold: true),
          const Seg(' account and the personal data linked to it. You do '),
          const Seg('not', bold: true),
          const Seg(
            ' need to sign in. The same account is used on the website and in '
                'the ${LEGAL.appName} mobile app, so deleting it removes both.',
          ),
        ]),

        // "Never send your password" warning
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFFECACA)),
          ),
          child: LegalRichText(
            const [
              Seg('Never send your password.', bold: true),
              Seg(
                ' We will never ask for it. We confirm it is you by '
                    'contacting the email address registered on the account.',
              ),
            ],
            style: AppTextStyles.bodySmall.copyWith(
              color: const Color(0xFF7F1D1D),
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ),

        const LegalH2('What will be deleted'),
        const LegalList([
          [
            Seg(
              'Your login (email and password) and your profile — name, roll '
                  'number, class/section, picture link.',
            ),
          ],
          [
            Seg(
              'Your learning records — assigned practicals, marks, VR '
                  'practical results, quiz records and activity logs.',
            ),
          ],
          [
            Seg(
              'Notification or support records that contain your email '
                  'address.',
            ),
          ],
        ]),

        const LegalH2('What may be kept'),
        LegalP([
          const Seg(
            'Nothing about your account is kept for other purposes. '
                'Short-lived technical copies (such as provider backups or '
                'logs) may remain until they expire normally. If we are ever '
                'legally required to keep something, we will tell you what, '
                'why and for how long. Suspending an account is not deletion '
                '— we delete it. Details are in our ',
          ),
          Seg('Privacy Policy', onTap: () => openPrivacyPolicy(context)),
          const Seg('.'),
        ]),

        const LegalH2('How it works'),
        const LegalList(
          numbered: true,
          [
            [Seg('Send the form below with your registered email address.')],
            [
              Seg(
                'We email that address to confirm the request really comes '
                    'from you.',
              ),
            ],
            [Seg('An administrator deletes your account and linked data.')],
            [
              Seg(
                'We aim to finish within ${LEGAL.deletionTargetDays} days of '
                    'confirming your request.',
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),

        if (_status == _Status.done)
          _SuccessCard(email: _submittedEmail, contact: email)
        else
          _form(context),

        const SizedBox(height: 18),
        LegalP([
          const Seg('Prefer email? Write to '),
          email,
          const Seg(' from the email address registered on your account.'),
        ]),
      ],
    );
  }

  Widget _form(BuildContext context) {
    final sending = _status == _Status.sending;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Request Account Deletion',
          style: AppTextStyles.headingSmall.copyWith(
            fontWeight: FontWeight.w700,
            color: const Color(0xFF111827),
            fontSize: 17.5,
          ),
        ),
        const SizedBox(height: 14),

        _label('Registered email address', required: true),
        TextField(
          controller: _email,
          enabled: !sending,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.next,
          maxLength: 254,
          decoration: _decoration('student@example.com'),
        ),
        const SizedBox(height: 14),

        _label('Full name on the account', optionalNote: '(optional)'),
        TextField(
          controller: _name,
          enabled: !sending,
          keyboardType: TextInputType.name,
          autofillHints: const [AutofillHints.name],
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          maxLength: 100,
          decoration: _decoration(null),
        ),
        const SizedBox(height: 14),

        _label(
          'Anything we should know?',
          optionalNote: '(optional — no passwords)',
        ),
        TextField(
          controller: _note,
          enabled: !sending,
          minLines: 3,
          maxLines: 5,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          decoration: _decoration(null),
        ),
        const SizedBox(height: 10),

        InkWell(
          onTap: sending ? null : () => setState(() => _agree = !_agree),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _agree,
                    activeColor: const Color(0xFFDC2626),
                    onChanged: sending
                        ? null
                        : (value) => setState(() => _agree = value ?? false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'I understand that deleting my account is permanent and '
                        'cannot be undone.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: const Color(0xFF1F2937),
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (_error.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: Color(0xFFB91C1C),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _error,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: const Color(0xFFB91C1C),
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: sending ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFDC2626).withValues(
                alpha: 0.6,
              ),
              disabledForegroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15.5,
              ),
            ),
            child: sending
                ? const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 10),
                Text('Sending…'),
              ],
            )
                : const Text('Request Account Deletion'),
          ),
        ),
      ],
    );
  }

  Widget _label(
      String text, {
        bool required = false,
        String? optionalNote,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          text: text,
          style: AppTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F2937),
            fontSize: 13.5,
          ),
          children: [
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Color(0xFFDC2626)),
              ),
            if (optionalNote != null)
              TextSpan(
                text: ' $optionalNote',
                style: const TextStyle(
                  color: Color(0xFF6B7280),
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ),
      ),
    );
  }

  InputDecoration _decoration(String? hint) {
    OutlineInputBorder border(Color color, {double width = 1.2}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14.5),
      counterText: '', // length is enforced, not displayed (as on the web)
      filled: true,
      fillColor: Colors.white,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: border(const Color(0xFFD1D5DB)),
      enabledBorder: border(const Color(0xFFD1D5DB)),
      disabledBorder: border(const Color(0xFFE5E7EB)),
      focusedBorder: border(const Color(0xFF3B82F6), width: 1.8),
    );
  }
}

/// "Request received" confirmation (website: the green status box).
class _SuccessCard extends StatelessWidget {
  const _SuccessCard({required this.email, required this.contact});

  final String email;
  final Seg contact;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.bodySmall.copyWith(
      color: const Color(0xFF14532D),
      fontSize: 13.5,
      height: 1.55,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF86EFAC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                size: 22,
                color: Color(0xFF166534),
              ),
              const SizedBox(width: 8),
              Text(
                'Request received',
                style: style.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 15.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LegalRichText(
            [
              const Seg('Thank you. If an account exists for '),
              Seg(email, bold: true),
              const Seg(
                ', we will email that address to confirm the request before '
                    'anything is deleted. Please check your inbox (and spam '
                    'folder). If you do not hear from us, contact ',
              ),
              contact,
              const Seg('.'),
            ],
            style: style,
          ),
        ],
      ),
    );
  }
}
