import 'package:flutter/material.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/lucide_doodle_icons.dart';
import '../../models/teacher_practical_detail.dart';
import '../../repositories/teacher_labs_repository.dart';
import 'teacher_vr_preview_screen.dart';

/// Lab details for a teacher — what "Preview Lab" opens.
///
/// Ported from the website's `TeacherPracticalDetail.tsx` and laid out
/// like the Student Portal's Lab Details screen (compact gradient
/// header, one expandable section at a time, a bottom action bar)
/// instead of the website's two-column cards. One screen serves every
/// practical: it loads that practical's own content by id, so each
/// Biology lab shows its own objectives, apparatus, theory, procedure
/// and precautions — with the website's wording, including the
/// English / اردو switch.
///
/// "Preview VR Scenario" opens [TeacherVrPreviewScreen] for the
/// practical's linked VR scenario (a preview only — nothing is started
/// or recorded).
class TeacherPracticalDetailScreen extends StatefulWidget {
  const TeacherPracticalDetailScreen({super.key, required this.practicalId});

  final String practicalId;

  @override
  State<TeacherPracticalDetailScreen> createState() =>
      _TeacherPracticalDetailScreenState();
}

class _TeacherPracticalDetailScreenState
    extends State<TeacherPracticalDetailScreen> {
  final TeacherLabsRepository _repository = TeacherLabsRepository();

  late Future<TeacherPracticalDetail?> _future;

  bool _urdu = false;
  int? _expandedSection = 0;
  bool _isOpeningVr = false;

  @override
  void initState() {
    super.initState();
    _future = _repository.loadPracticalDetail(widget.practicalId);
  }

  void _retry() {
    setState(() {
      _future = _repository.loadPracticalDetail(widget.practicalId);
    });
  }

  void _toggleSection(int index) {
    setState(() {
      _expandedSection = _expandedSection == index ? null : index;
    });
  }

  /// Goes back one step — to the Biology Lab list the teacher came from
  /// (not all the way to the hub).
  void _backToVirtualLabs() {
    Navigator.of(context).maybePop();
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFFDC2626) : null,
      ),
    );
  }

  Future<void> _previewVrScenario(String title) async {
    if (_isOpeningVr) return;

    setState(() => _isOpeningVr = true);

    try {
      final url = await _repository.findVrScenarioUrl(widget.practicalId);

      if (!mounted) return;

      if (url == null) {
        _showMessage('No VR scenario available for preview yet.', isError: true);
        return;
      }

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TeacherVrPreviewScreen(title: title, url: url),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        'Unable to open the VR scenario. Please try again.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isOpeningVr = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kEmerald50,
      body: DecoratedBox(
        // Website: from-emerald-50 via-green-50/30 to-teal-50.
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_kEmerald50, Color(0xFFF3FCF6), Color(0xFFF0FDFA)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: _GlowBackground()),
            FutureBuilder<TeacherPracticalDetail?>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const _LoadingView();
                }

                if (snapshot.hasError) {
                  return _ErrorView(
                    message: snapshot.error.toString(),
                    onRetry: _retry,
                    onBack: _backToVirtualLabs,
                  );
                }

                final detail = snapshot.data;

                if (detail == null) {
                  return _NotFoundView(onBack: _backToVirtualLabs);
                }

                return _buildContent(detail);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(TeacherPracticalDetail detail) {
    final content = detail.contentFor(urdu: _urdu);
    final labels = _urdu ? _kUrduLabels : _kEnglishLabels;
    final title = content.title.trim().isNotEmpty ? content.title : detail.title;
    final sections = _buildSections(content, labels);

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  8,
                  AppSpacing.screenPadding,
                  100,
                ),
                sliver: SliverList.list(
                  children: [
                    _BackLink(onTap: _backToVirtualLabs),
                    const SizedBox(height: 12),
                    _Hero(
                      subject: detail.subject,
                      title: title,
                      isUrdu: _urdu,
                      onLanguageChanged: (urdu) {
                        setState(() => _urdu = urdu);
                      },
                    ),
                    const SizedBox(height: 16),
                    // Content follows the language: right-to-left in
                    // Urdu, like the website's `dir="rtl"`.
                    Directionality(
                      textDirection:
                      _urdu ? TextDirection.rtl : TextDirection.ltr,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!content.hasAnyContent) ...[
                            _NoContentBanner(text: labels.noContent),
                            const SizedBox(height: 16),
                          ],
                          for (var i = 0; i < sections.length; i++)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: i == sections.length - 1 ? 0 : 10,
                              ),
                              child: _ExpandableSection(
                                title: sections[i].title,
                                iconSvg: sections[i].iconSvg,
                                isExpanded: _expandedSection == i,
                                isUrdu: _urdu,
                                onTap: () => _toggleSection(i),
                                child: sections[i].child,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _ActionBar(
            isOpening: _isOpeningVr,
            onPressed: () => _previewVrScenario(title),
          ),
        ),
      ],
    );
  }

  /// Same cards, in the same order, as the website's teacher page:
  /// Objectives, Apparatus, Theory & Concept, Procedure, Precautions.
  /// (A section only appears when the practical has content for it.)
  List<_SectionSpec> _buildSections(
      TeacherPracticalContent content,
      _Labels labels,
      ) {
    final sections = <_SectionSpec>[];

    if (content.objectives.isNotEmpty) {
      sections.add(
        _SectionSpec(
          title: labels.objectives,
          iconSvg: LucideDoodleSvg.listChecks,
          child: _BulletList(
            items: content.objectives,
            isUrdu: _urdu,
            gradientDot: true,
          ),
        ),
      );
    }

    if (content.apparatus.isNotEmpty) {
      sections.add(
        _SectionSpec(
          title: labels.apparatus,
          iconSvg: LucideDoodleSvg.microscope,
          child: _ApparatusPills(items: content.apparatus, isUrdu: _urdu),
        ),
      );
    }

    if (content.theory.trim().isNotEmpty) {
      sections.add(
        _SectionSpec(
          title: labels.theory,
          iconSvg: LucideDoodleSvg.bookOpen,
          child: _Paragraph(text: content.theory, isUrdu: _urdu),
        ),
      );
    }

    if (content.procedure.isNotEmpty) {
      sections.add(
        _SectionSpec(
          title: labels.procedure,
          iconSvg: _kCalculatorSvg,
          child: _NumberedSteps(items: content.procedure, isUrdu: _urdu),
        ),
      );
    }

    if (content.precautions.isNotEmpty) {
      sections.add(
        _SectionSpec(
          title: labels.precautions,
          iconSvg: LucideDoodleSvg.alertCircle,
          child: _BulletList(
            items: content.precautions,
            isUrdu: _urdu,
            gradientDot: false,
          ),
        ),
      );
    }

    return sections;
  }
}

//==============================================================
// LABELS — the website's fixed card headings, English and Urdu.
// Same wording as the student page (website TeacherPracticalDetail.tsx).
//==============================================================

class _Labels {
  const _Labels({
    required this.objectives,
    required this.apparatus,
    required this.theory,
    required this.procedure,
    required this.precautions,
    required this.noContent,
  });

  final String objectives;
  final String apparatus;
  final String theory;
  final String procedure;
  final String precautions;
  final String noContent;
}

const _Labels _kEnglishLabels = _Labels(
  objectives: 'Objectives',
  apparatus: 'Apparatus & Materials',
  theory: 'Theory',
  procedure: 'Procedure',
  precautions: 'Precautions',
  noContent: "The detailed content for this practical hasn't been added yet. "
      'Add it from the Practical Management form to see it here.',
);

const _Labels _kUrduLabels = _Labels(
  objectives: 'مقاصد',
  apparatus: 'آلات و مواد',
  theory: 'نظریہ',
  procedure: 'طریقہ کار',
  precautions: 'احتیاطی تدابیر',
  noContent: 'اس پریکٹیکل کا تفصیلی مواد ابھی تک شامل نہیں کیا گیا۔ '
      'اسے یہاں دیکھنے کے لیے پریکٹیکل مینجمنٹ فارم سے شامل کریں۔',
);

class _SectionSpec {
  const _SectionSpec({
    required this.title,
    required this.iconSvg,
    required this.child,
  });

  final String title;
  final String iconSvg;
  final Widget child;
}

//==============================================================
// STYLE CONSTANTS (the website's Biology / emerald theme)
//==============================================================

const Color _kEmerald50 = Color(0xFFECFDF5);
const Color _kEmerald100 = Color(0xFFD1FAE5);
const Color _kEmerald200 = Color(0xFFA7F3D0);
const Color _kEmerald400 = Color(0xFF34D399);
const Color _kEmerald600 = Color(0xFF059669);
const Color _kEmerald700 = Color(0xFF047857);
const Color _kTeal600 = Color(0xFF0D9488);
const Color _kGray700 = Color(0xFF374151);

/// Website hero: from-emerald-500 via-green-600 to-teal-600.
const List<Color> _kHeroGradient = [
  Color(0xFF10B981),
  Color(0xFF16A34A),
  Color(0xFF0D9488),
];

/// Lucide "calculator" — the website's icon for the Procedure card.
const String _kCalculatorSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <rect width="16" height="20" x="4" y="2" rx="2" />
  <line x1="8" x2="16" y1="6" y2="6" />
  <line x1="16" x2="16" y1="14" y2="18" />
  <path d="M16 10h.01" />
  <path d="M12 10h.01" />
  <path d="M8 10h.01" />
  <path d="M12 14h.01" />
  <path d="M8 14h.01" />
  <path d="M12 18h.01" />
  <path d="M8 18h.01" />
</svg>
''';

//==============================================================
// BACKGROUND, BACK LINK, HERO
//==============================================================

class _GlowBackground extends StatelessWidget {
  const _GlowBackground();

  @override
  Widget build(BuildContext context) {
    Widget circle(double size, Color color, double opacity) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: opacity),
        ),
      );
    }

    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(top: -80, right: -80, child: circle(220, _kEmerald400, 0.10)),
          Positioned(top: 380, left: -90, child: circle(190, _kTeal600, 0.06)),
          Positioned(bottom: 80, right: -70, child: circle(170, _kEmerald600, 0.06)),
        ],
      ),
    );
  }
}

class _BackLink extends StatelessWidget {
  const _BackLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.arrow_back_rounded, size: 17, color: _kEmerald600),
              const SizedBox(width: 6),
              Text(
                'Back to Virtual Labs',
                style: AppTextStyles.labelMedium.copyWith(
                  color: _kEmerald600,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.subject,
    required this.title,
    required this.isUrdu,
    required this.onLanguageChanged,
  });

  final String subject;
  final String title;
  final bool isUrdu;
  final ValueChanged<bool> onLanguageChanged;

  @override
  Widget build(BuildContext context) {
    // Exact website wording: "{subject} • Class 9 Sindh Board".
    final badgeText = subject.trim().isEmpty
        ? 'Class 9 Sindh Board'
        : '${subject.trim()} • Class 9 Sindh Board';

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _kHeroGradient,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _kHeroGradient.last.withValues(alpha: 0.24),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -22,
            bottom: -26,
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      badgeText,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  _LanguageToggle(
                    isUrdu: isUrdu,
                    onChanged: onLanguageChanged,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Directionality(
                textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    title,
                    style: AppTextStyles.headingSmall.copyWith(
                      color: Colors.white,
                      height: isUrdu ? 1.6 : 1.25,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// English / اردو pill — switching is instant (both languages are read
/// from the same already-loaded document).
class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle({required this.isUrdu, required this.onChanged});

  final bool isUrdu;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(String label, bool selected, VoidCallback onTap) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? const Color(0xFF111827) : Colors.white,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          option('English', !isUrdu, () => onChanged(false)),
          option('اردو', isUrdu, () => onChanged(true)),
        ],
      ),
    );
  }
}

//==============================================================
// EXPANDABLE SECTION (same accordion as the Student Lab Details)
//==============================================================

class _ExpandableSection extends StatelessWidget {
  const _ExpandableSection({
    required this.title,
    required this.iconSvg,
    required this.isExpanded,
    required this.isUrdu,
    required this.onTap,
    required this.child,
  });

  final String title;
  final String iconSvg;
  final bool isExpanded;
  final bool isUrdu;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isExpanded
              ? _kEmerald600.withValues(alpha: 0.35)
              : _kEmerald100,
          width: isExpanded ? 1.3 : 1,
        ),
        boxShadow: [
          if (isExpanded)
            BoxShadow(
              color: _kEmerald600.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
        ],
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _kEmerald600.withValues(
                          alpha: isExpanded ? 0.16 : 0.09,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: LucideDoodleIcon(
                        svg: iconSvg,
                        size: 18,
                        color: _kEmerald600,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: AppTextStyles.headingSmall.copyWith(
                          color: const Color(0xFF111827),
                          fontSize: isUrdu ? 16 : 15,
                          height: isUrdu ? 1.6 : null,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: _kEmerald600,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 260),
            firstCurve: Curves.easeOut,
            secondCurve: Curves.easeOut,
            sizeCurve: Curves.easeOutCubic,
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Divider(color: _kEmerald600.withValues(alpha: 0.15)),
                  const SizedBox(height: 10),
                  child,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

//==============================================================
// SECTION CONTENT
//==============================================================

TextStyle _bodyStyle(bool isUrdu, {double size = 14.5}) {
  return AppTextStyles.bodyMedium.copyWith(
    color: _kGray700,
    fontSize: isUrdu ? size + 1 : size,
    height: isUrdu ? 1.9 : 1.55,
  );
}

class _Paragraph extends StatelessWidget {
  const _Paragraph({required this.text, required this.isUrdu});

  final String text;
  final bool isUrdu;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: _bodyStyle(isUrdu).copyWith(height: isUrdu ? 2.0 : 1.65));
  }
}

class _BulletList extends StatelessWidget {
  const _BulletList({
    required this.items,
    required this.isUrdu,
    required this.gradientDot,
  });

  final List<String> items;
  final bool isUrdu;

  /// Objectives use the hero gradient for their dots; Precautions use
  /// the plain emerald-400 dot (as on the website).
  final bool gradientDot;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: isUrdu ? 12 : 8),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: gradientDot ? null : _kEmerald400,
                      gradient: gradientDot
                          ? const LinearGradient(colors: _kHeroGradient)
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(child: Text(items[i], style: _bodyStyle(isUrdu))),
              ],
            ),
          ),
      ],
    );
  }
}

/// Apparatus as outlined pills that wrap onto as many lines as needed
/// (the website's badge row).
class _ApparatusPills extends StatelessWidget {
  const _ApparatusPills({required this.items, required this.isUrdu});

  final List<String> items;
  final bool isUrdu;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.6),
              border: Border.all(color: _kEmerald200),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              item,
              style: TextStyle(
                fontSize: isUrdu ? 14.5 : 13.5,
                fontWeight: FontWeight.w500,
                color: _kEmerald700,
                height: isUrdu ? 1.7 : 1.2,
              ),
            ),
          ),
      ],
    );
  }
}

class _NumberedSteps extends StatelessWidget {
  const _NumberedSteps({required this.items, required this.isUrdu});

  final List<String> items;
  final bool isUrdu;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: _kHeroGradient),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: isUrdu ? 0 : 2),
                    child: Text(items[i], style: _bodyStyle(isUrdu)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _NoContentBanner extends StatelessWidget {
  const _NoContentBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFD97706),
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodySmall.copyWith(
                color: const Color(0xFF92400E),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

//==============================================================
// BOTTOM ACTION BAR — "Preview VR Scenario"
//==============================================================

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.isOpening, required this.onPressed});

  final bool isOpening;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        9,
        AppSpacing.screenPadding,
        0,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: _kEmerald100)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 11),
        child: Container(
          width: double.infinity,
          height: 46,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: _kHeroGradient),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: _kEmerald600.withValues(alpha: 0.24),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ElevatedButton.icon(
            onPressed: isOpening ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.transparent,
              disabledForegroundColor: Colors.white,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            icon: isOpening
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
                : const Icon(Icons.play_arrow_rounded, size: 22),
            label: Text(
              isOpening ? 'Opening VR Scenario...' : 'Preview VR Scenario',
              style: AppTextStyles.buttonSmall,
            ),
          ),
        ),
      ),
    );
  }
}

//==============================================================
// LOADING / NOT FOUND / ERROR
//==============================================================

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: 8,
            ),
            child: _BackLink(
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 32,
                    height: 32,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: _kEmerald600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Loading practical content...',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: const Color(0xFF6B7280),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 60),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotFoundView extends StatelessWidget {
  const _NotFoundView({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return _CenteredMessage(
      title: 'Practical Not Found',
      message:
      'The practical you are looking for does not exist or is not accessible.',
      buttonLabel: 'Back to Virtual Labs',
      onPressed: onBack,
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.onRetry,
    required this.onBack,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return _CenteredMessage(
      title: 'Unable to load practical',
      message: message,
      buttonLabel: 'Try Again',
      onPressed: onRetry,
      secondaryLabel: 'Back to Virtual Labs',
      onSecondary: onBack,
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.fromLTRB(22, 32, 22, 26),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LucideDoodleIcon(
                  svg: LucideDoodleSvg.alertCircle,
                  size: 56,
                  color: Color(0xFFD1D5DB),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headingMedium.copyWith(
                    color: const Color(0xFF111827),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: const Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton(
                    onPressed: onPressed,
                    style: FilledButton.styleFrom(
                      backgroundColor: _kEmerald600,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(buttonLabel),
                  ),
                ),
                if (secondaryLabel != null) ...[
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: onSecondary,
                    child: Text(
                      secondaryLabel!,
                      style: const TextStyle(color: _kEmerald600),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
