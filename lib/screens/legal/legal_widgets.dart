import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/constants/legal_config.dart';
import 'delete_account_screen.dart';
import 'privacy_policy_screen.dart';

const Color _kLink = Color(0xFF1D4ED8);
const Color _kBodyText = Color(0xFF374151);

/// Copies the contact address — the website opens a `mailto:` link; the app
/// has no mail-launcher package, so the address is copied for pasting.
Future<void> copyPrivacyEmail(BuildContext context) async {
  await Clipboard.setData(const ClipboardData(text: LEGAL.privacyEmail));

  if (!context.mounted) return;
  AppSnackbar.showSuccess(
    context,
    'Email address copied: ${LEGAL.privacyEmail}',
  );
}

/// Name given to every legal page route, so "Back to Sign In" can close
/// all of them in one go (they may be stacked after following in-text
/// links between the two pages).
const String _kLegalRouteName = 'legal-page';

/// The name shown in the page header and footer (website: `APP_NAME` in
/// `LegalLayout.tsx`).
const String kLegalDisplayName = 'VR LabeXplorer';

/// Website: "← Back to Sign In" — leaves the legal pages and returns to
/// the screen they were opened from (the Student Sign In page).
void backToSignIn(BuildContext context) {
  Navigator.of(context).popUntil(
        (route) => route.settings.name != _kLegalRouteName,
  );
}

void openPrivacyPolicy(BuildContext context, {bool replace = false}) {
  final route = MaterialPageRoute<void>(
    settings: const RouteSettings(name: _kLegalRouteName),
    builder: (_) => const PrivacyPolicyScreen(),
  );

  replace
      ? Navigator.of(context).pushReplacement(route)
      : Navigator.of(context).push(route);
}

void openDeleteAccount(BuildContext context, {bool replace = false}) {
  final route = MaterialPageRoute<void>(
    settings: const RouteSettings(name: _kLegalRouteName),
    builder: (_) => const DeleteAccountScreen(),
  );

  replace
      ? Navigator.of(context).pushReplacement(route)
      : Navigator.of(context).push(route);
}

// ============================================================
// "Privacy Policy · Request Account Deletion"
// ============================================================

/// Website: `LegalLinks.tsx`. [replace] swaps the current legal page for
/// the other one (used in the footer so pages don't pile up).
class LegalLinks extends StatelessWidget {
  const LegalLinks({
    super.key,
    this.replace = false,
    this.color = const Color(0xFF475569),
  });

  final bool replace;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.bodySmall.copyWith(
      color: color,
      fontSize: 13,
      decoration: TextDecoration.underline,
      decorationColor: color,
    );

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 4,
      children: [
        InkWell(
          onTap: () => openPrivacyPolicy(context, replace: replace),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text('Privacy Policy', style: style),
          ),
        ),
        Text('·', style: style.copyWith(decoration: TextDecoration.none)),
        InkWell(
          onTap: () => openDeleteAccount(context, replace: replace),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text('Request Account Deletion', style: style),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// PAGE SHELL — website `LegalLayout.tsx`
// ============================================================

class LegalScaffold extends StatelessWidget {
  const LegalScaffold({
    super.key,
    required this.title,
    required this.children,
    this.currentPage,
  });

  final String title;
  final List<Widget> children;

  /// 'privacy' | 'delete' — which page this is (footer replaces, not stacks).
  final String? currentPage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 2,
        titleSpacing: 0,
        title: Row(
          children: [
            const AppLogo(
              size: 30,
              showBackground: false,
              showShadow: false,
            ),
            const SizedBox(width: 10),
            const Text(
              kLegalDisplayName,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Back to Home',
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            icon: const Icon(Icons.home_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.headingMedium.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF111827),
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: children,
                    ),
                  ),
                  // Website: "← Back to Sign In" below the content.
                  const SizedBox(height: 18),
                  InkWell(
                    onTap: () => backToSignIn(context),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.arrow_back_rounded,
                            size: 18,
                            color: _kLink,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Back to Sign In',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: _kLink,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Center(child: LegalLinks(replace: true)),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      '© ${DateTime.now().year} $kLegalDisplayName',
                      style: AppTextStyles.caption.copyWith(
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// DEVELOPER NOTICE (website: the amber box that only shows in dev)
// ============================================================

/// Shown only in debug builds while the contact email is still the
/// `CHANGE_ME…` placeholder — never to real users.
class LegalDevNotice extends StatelessWidget {
  const LegalDevNotice({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode || !LEGAL.isPlaceholderEmail) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: Text(
        'Developer notice: set a real privacyEmail in legal_config.dart '
            'before publishing. (This box only shows in debug builds.)',
        style: AppTextStyles.bodySmall.copyWith(
          color: const Color(0xFF78350F),
          fontSize: 13,
        ),
      ),
    );
  }
}

// ============================================================
// TEXT BUILDING BLOCKS
// ============================================================

/// A piece of a paragraph: plain, bold or a tappable link.
class Seg {
  const Seg(this.text, {this.bold = false, this.onTap});

  final String text;
  final bool bold;
  final VoidCallback? onTap;
}

/// Rich paragraph text that wraps normally and supports links.
class LegalRichText extends StatefulWidget {
  const LegalRichText(this.segments, {super.key, this.style});

  LegalRichText.plain(String text, {super.key, this.style})
      : segments = [Seg(text)];

  final List<Seg> segments;
  final TextStyle? style;

  @override
  State<LegalRichText> createState() => _LegalRichTextState();
}

class _LegalRichTextState extends State<LegalRichText> {
  final List<TapGestureRecognizer> _recognizers = [];

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  TapGestureRecognizer _recognizerFor(VoidCallback onTap) {
    final recognizer = TapGestureRecognizer()..onTap = onTap;
    _recognizers.add(recognizer);
    return recognizer;
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();

    final base = widget.style ??
        AppTextStyles.bodyMedium.copyWith(
          color: _kBodyText,
          height: 1.6,
          fontSize: 14.5,
        );

    return Text.rich(
      TextSpan(
        style: base,
        children: [
          for (final seg in widget.segments)
            TextSpan(
              text: seg.text,
              style: seg.onTap != null
                  ? base.copyWith(
                color: _kLink,
                decoration: TextDecoration.underline,
                decorationColor: _kLink,
              )
                  : seg.bold
                  ? base.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF111827),
              )
                  : null,
              recognizer: seg.onTap == null ? null : _recognizerFor(seg.onTap!),
            ),
        ],
      ),
    );
  }
}

class LegalH2 extends StatelessWidget {
  const LegalH2(this.text, {super.key, this.first = false});

  final String text;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: first ? 0 : 24, bottom: 8),
      child: Text(
        text,
        style: AppTextStyles.headingSmall.copyWith(
          fontWeight: FontWeight.w700,
          color: const Color(0xFF111827),
          fontSize: 17.5,
          height: 1.3,
        ),
      ),
    );
  }
}

class LegalP extends StatelessWidget {
  const LegalP(this.segments, {super.key});

  LegalP.text(String text, {super.key}) : segments = [Seg(text)];

  final List<Seg> segments;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LegalRichText(segments),
    );
  }
}

/// Bulleted or numbered list.
class LegalList extends StatelessWidget {
  const LegalList(this.items, {super.key, this.numbered = false});

  final List<List<Seg>> items;
  final bool numbered;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: numbered ? 26 : 18,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(
                        numbered ? '${i + 1}.' : '•',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: _kBodyText,
                          height: 1.6,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: LegalRichText(items[i])),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Convenience: a link segment that copies the contact email.
Seg emailSeg(BuildContext context) => Seg(
  LEGAL.privacyEmail,
  onTap: () => copyPrivacyEmail(context),
);
