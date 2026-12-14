import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/lucide_doodle_icons.dart';
import '../../models/practical_content.dart';
import '../../models/practical_result.dart';
import '../../models/student_practical.dart';
import '../../repositories/practical_repository.dart';
import '../../services/practical_results_service.dart';
import 'vr_lab_screen.dart';

class LabDetailsScreen extends StatefulWidget {
  const LabDetailsScreen({
    super.key,
    required this.practical,
  });

  final StudentPractical practical;

  @override
  State<LabDetailsScreen> createState() {
    return _LabDetailsScreenState();
  }
}

class _LabDetailsScreenState extends State<LabDetailsScreen> {
  final PracticalRepository _repository =
  PracticalRepository();

  final PracticalResultsService _resultsService =
  PracticalResultsService();

  late final Future<PracticalDocument?> _documentFuture;

  /// The practical's document — English first, then replaced by the same
  /// document with its Urdu `*_ur` fields once they are ready.
  PracticalDocument? _document;

  StreamSubscription<StudentPractical?>? _practicalSubscription;
  StreamSubscription<SavedResult?>? _resultSubscription;

  /// Live copies, so the hero updates the instant a result is saved —
  /// from this app or from the website.
  StudentPractical? _livePractical;
  SavedResult? _result;

  bool _isLaunching = false;
  int? _expandedSection = 0;

  bool _urdu = false;
  bool _translating = false;

  StudentPractical get practical => _livePractical ?? widget.practical;

  /// Website: Completed = Unity says so (permanent once true) OR an older
  /// completed record.
  bool get _isCompleted =>
      practical.isCompleted || (_result?.completed ?? false);

  bool get _showProgress => _isCompleted || _result != null;

  /// Website: `scorePercent`.
  int? get _scorePercent {
    final result = _result;

    if (result != null && result.maxScore > 0) {
      return result.scorePercent;
    }

    return practical.marksObtained?.round();
  }

  @override
  void initState() {
    super.initState();

    _documentFuture = _repository
        .loadPracticalDocument(
      practicalId: widget.practical.practicalId,
      title: widget.practical.practicalTitle,
    )
        .then((document) {
      if (document != null) _prepareUrdu(document);
      return document;
    });

    _practicalSubscription = _repository
        .watchStudentPractical(widget.practical.id)
        .listen(
          (updated) {
        if (!mounted || updated == null) return;
        setState(() => _livePractical = updated);
      },
      onError: (Object _) {},
    );

    _resultSubscription = _resultsService
        .watchResult(widget.practical.practicalId)
        .listen(
          (result) {
        if (!mounted) return;
        setState(() => _result = result);
      },
      onError: (Object _) {},
    );
  }

  @override
  void dispose() {
    _practicalSubscription?.cancel();
    _resultSubscription?.cancel();
    super.dispose();
  }

  /// Fetches (and, the first time, translates and caches) the Urdu text in
  /// the background so switching language is instant — website:
  /// `getPracticalWithUrdu`.
  Future<void> _prepareUrdu(PracticalDocument document) async {
    if (mounted) setState(() => _translating = true);

    try {
      final withUrdu = await _repository.withUrdu(document);

      if (!mounted) return;
      setState(() => _document = withUrdu);
    } catch (_) {
      // English stays available.
    } finally {
      if (mounted) setState(() => _translating = false);
    }
  }

  void _setLanguage({required bool urdu}) {
    if (_urdu == urdu) return;
    setState(() => _urdu = urdu);
  }

  Color get _subjectColor {
    switch (practical.subject.trim().toLowerCase()) {
      case 'physics':
        return AppColors.physics;

      case 'chemistry':
        return AppColors.chemistry;

      case 'biology':
        return AppColors.biology;

      default:
        return AppColors.primary;
    }
  }

  // Website wording: Review / Practice Again · Retry VR Practical ·
  // Start VR Practical.
  String get _launchButtonText {
    if (_isCompleted) {
      return 'Review / Practice Again';
    }

    if (_result != null) {
      return 'Retry VR Practical';
    }

    return 'Start VR Practical';
  }

  IconData get _launchButtonIcon {
    if (_isCompleted) {
      return Icons.replay_rounded;
    }

    return Icons.play_arrow_rounded;
  }

  Future<void> _launchVrPractical() async {
    if (_isLaunching) {
      return;
    }

    setState(() {
      _isLaunching = true;
    });

    try {
      if (practical.isPending) {
        await _repository.startPractical(
          practical,
        );
      }

      final scenario =
      await _repository.getVrScenario(
        practical,
      );

      if (!mounted) {
        return;
      }

      if (scenario == null) {
        _showMessage(
          'No active VR scenario is available for this practical.',
          isError: true,
        );
        return;
      }

      if (scenario.resolvedUrl.trim().isEmpty) {
        _showMessage(
          'The VR scenario link is missing.',
          isError: true,
        );
        return;
      }

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => VrLabScreen(
            practical: practical,
            scenario: scenario,
          ),
        ),
      );
    } on PracticalRepositoryException catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage(
        error.message,
        isError: true,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      _showMessage(
        'Unable to launch this VR experiment. Please try again.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLaunching = false;
        });
      }
    }
  }

  void _showMessage(
      String message, {
        bool isError = false,
      }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
        isError ? AppColors.error : null,
      ),
    );
  }

  void _toggleSection(int index) {
    setState(() {
      _expandedSection =
      _expandedSection == index ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: FutureBuilder<PracticalDocument?>(
        future: _documentFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return _LoadingView(
              subjectColor: _subjectColor,
            );
          }

          if (snapshot.hasError) {
            return _ErrorView(
              message: snapshot.error.toString(),
              subjectColor: _subjectColor,
            );
          }

          final document = _document ?? snapshot.data;

          if (document == null) {
            return _MissingContentView(
              practical: practical,
              subjectColor: _subjectColor,
            );
          }

          // English or Urdu — switching is instant (same document).
          final content = PracticalRepository.contentFromDocument(
            document,
            urdu: _urdu,
          );

          final contentIsEmpty =
              !content.hasTheory &&
                  !content.hasObjectives &&
                  !content.hasApparatus &&
                  !content.hasProcedure &&
                  !content.hasObservations &&
                  !content.hasResult &&
                  !content.hasPrecautions;

          return Stack(
            children: [
              Positioned.fill(
                child: _DetailsBackground(
                  subjectColor: _subjectColor,
                ),
              ),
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
                        90,
                      ),
                      sliver: SliverList.list(
                        children: [
                          _BackToLabsLink(
                            color: _subjectColor,
                          ),

                          const SizedBox(height: 12),

                          _LabHeader(
                            practical: practical,
                            content: content,
                            subjectColor: _subjectColor,
                            urdu: _urdu,
                            translating: _translating,
                            onLanguageChanged: _setLanguage,
                            isCompleted: _isCompleted,
                            result: _result,
                          ),

                          const SizedBox(height: 16),

                          // Website "Your Progress" card — as soon as
                          // there is a saved result, not only after
                          // completion.
                          if (_showProgress) ...[
                            _ProgressCard(
                              result: _result,
                              scorePercent: _scorePercent,
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Urdu reads right-to-left: icons and text
                          // mirror, like the website's dir="rtl".
                          Directionality(
                            textDirection: _urdu
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                              children: [
                                if (contentIsEmpty) ...[
                                  _NoContentBanner(urdu: _urdu),
                                  const SizedBox(height: 20),
                                ],
                                ..._buildSections(content),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: _LaunchBar(
        subjectColor: _subjectColor,
        buttonText: _launchButtonText,
        buttonIcon: _launchButtonIcon,
        isLaunching: _isLaunching,
        onLaunch: _launchVrPractical,
      ),
    );
  }

  List<Widget> _buildSections(
      PracticalContent content,
      ) {
    final sections = <_SectionData>[];
    final labels = _urdu ? _SectionLabels.urdu : _SectionLabels.english;

    // Order and per-section color/icon match the website's
    // StudentPracticalDetail.tsx exactly (ListChecks/blue-600,
    // Beaker/emerald-600, BookOpen/purple-600, Microscope/indigo-600,
    // Microscope/cyan-600, CheckCircle/green-600, AlertCircle/red-600,
    // MessageCircleQuestion/amber-600).
    if (content.objectives.isNotEmpty) {
      sections.add(
        _SectionData(
          title: labels.objectivesTitle,
          subtitle: labels.objectivesSubtitle,
          iconSvg: LucideDoodleSvg.listChecks,
          color: const Color(0xFF2563EB),
          child: _BulletContent(
            items: content.objectives,
            iconSvg: LucideDoodleSvg.checkCircle,
            color: const Color(0xFF16A34A),
          ),
        ),
      );
    }

    if (content.apparatus.isNotEmpty) {
      sections.add(
        _SectionData(
          title: labels.apparatusTitle,
          subtitle: labels.apparatusSubtitle,
          iconSvg: LucideDoodleSvg.beaker,
          color: const Color(0xFF059669),
          child: _ApparatusGridContent(
            items: content.apparatus,
            color: const Color(0xFF059669),
          ),
        ),
      );
    }

    if (content.theory.trim().isNotEmpty) {
      sections.add(
        _SectionData(
          title: labels.theoryTitle,
          subtitle: labels.theorySubtitle,
          iconSvg: LucideDoodleSvg.bookOpen,
          color: const Color(0xFF9333EA),
          child: _ParagraphContent(
            text: content.theory,
          ),
        ),
      );
    }

    if (content.procedure.isNotEmpty) {
      sections.add(
        _SectionData(
          title: labels.procedureTitle,
          subtitle: labels.procedureSubtitle,
          iconSvg: LucideDoodleSvg.microscope,
          color: const Color(0xFF4F46E5),
          child: _NumberedContent(
            items: content.procedure,
            color: const Color(0xFF4F46E5),
          ),
        ),
      );
    }

    if (content.observations.trim().isNotEmpty) {
      sections.add(
        _SectionData(
          title: labels.observationsTitle,
          subtitle: labels.observationsSubtitle,
          iconSvg: LucideDoodleSvg.microscope,
          color: const Color(0xFF0891B2),
          child: _ParagraphContent(
            text: content.observations,
          ),
        ),
      );
    }

    if (content.result.trim().isNotEmpty) {
      sections.add(
        _SectionData(
          title: labels.resultTitle,
          subtitle: labels.resultSubtitle,
          iconSvg: LucideDoodleSvg.checkCircle,
          color: const Color(0xFF16A34A),
          child: _ParagraphContent(
            text: content.result,
            emphasize: true,
          ),
        ),
      );
    }

    if (content.precautions.isNotEmpty) {
      sections.add(
        _SectionData(
          title: labels.precautionsTitle,
          subtitle: labels.precautionsSubtitle,
          iconSvg: LucideDoodleSvg.alertCircle,
          color: const Color(0xFFDC2626),
          child: _BulletContent(
            items: content.precautions,
            iconSvg: LucideDoodleSvg.alertCircle,
            color: const Color(0xFFDC2626),
          ),
        ),
      );
    }

    if (content.vivaQuestions.isNotEmpty) {
      sections.add(
        _SectionData(
          title: labels.vivaTitle,
          subtitle: labels.vivaSubtitle,
          iconSvg: LucideDoodleSvg.messageCircleQuestion,
          color: const Color(0xFFD97706),
          child: _VivaQuestionsContent(
            questions: content.vivaQuestions,
          ),
        ),
      );
    }

    return List.generate(
      sections.length,
          (index) {
        final section = sections[index];

        return Padding(
          padding: EdgeInsets.only(
            bottom:
            index == sections.length - 1
                ? 0
                : 10,
          ),
          child: _ExpandableSection(
            title: section.title,
            subtitle: section.subtitle,
            iconSvg: section.iconSvg,
            color: section.color,
            isExpanded:
            _expandedSection == index,
            onTap: () => _toggleSection(index),
            child: section.child,
          ),
        );
      },
    );
  }
}

class _SectionData {
  const _SectionData({
    required this.title,
    required this.subtitle,
    required this.iconSvg,
    required this.color,
    required this.child,
  });

  final String title;
  final String subtitle;
  final String iconSvg;
  final Color color;
  final Widget child;
}

class _DetailsBackground extends StatelessWidget {
  const _DetailsBackground({
    required this.subjectColor,
  });

  final Color subjectColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark =
        theme.brightness == Brightness.dark;

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Stack(
        children: [
          Positioned(
            top: -80,
            right: -80,
            child: _GlowCircle(
              size: 220,
              color: subjectColor,
              opacity: isDark ? 0.13 : 0.07,
            ),
          ),
          Positioned(
            top: 380,
            left: -90,
            child: _GlowCircle(
              size: 190,
              color: AppColors.scienceCyan,
              opacity: isDark ? 0.10 : 0.05,
            ),
          ),
          Positioned(
            bottom: 80,
            right: -70,
            child: _GlowCircle(
              size: 170,
              color: AppColors.sciencePurple,
              opacity: isDark ? 0.10 : 0.05,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(
          alpha: opacity,
        ),
      ),
    );
  }
}

/// Section headings + subtitles. The website keeps these as fixed
/// English / Urdu label maps (they are interface text, not stored in
/// Firestore).
class _SectionLabels {
  const _SectionLabels({
    required this.objectivesTitle,
    required this.objectivesSubtitle,
    required this.apparatusTitle,
    required this.apparatusSubtitle,
    required this.theoryTitle,
    required this.theorySubtitle,
    required this.procedureTitle,
    required this.procedureSubtitle,
    required this.observationsTitle,
    required this.observationsSubtitle,
    required this.resultTitle,
    required this.resultSubtitle,
    required this.precautionsTitle,
    required this.precautionsSubtitle,
    required this.vivaTitle,
    required this.vivaSubtitle,
  });

  final String objectivesTitle;
  final String objectivesSubtitle;
  final String apparatusTitle;
  final String apparatusSubtitle;
  final String theoryTitle;
  final String theorySubtitle;
  final String procedureTitle;
  final String procedureSubtitle;
  final String observationsTitle;
  final String observationsSubtitle;
  final String resultTitle;
  final String resultSubtitle;
  final String precautionsTitle;
  final String precautionsSubtitle;
  final String vivaTitle;
  final String vivaSubtitle;

  static const english = _SectionLabels(
    objectivesTitle: 'Objectives',
    objectivesSubtitle: 'What you will learn',
    apparatusTitle: 'Apparatus & Materials',
    apparatusSubtitle: 'Equipment required',
    theoryTitle: 'Theory',
    theorySubtitle: 'Understand the scientific concept',
    procedureTitle: 'Procedure',
    procedureSubtitle: 'Follow each step carefully',
    observationsTitle: 'Observations',
    observationsSubtitle: 'What you should notice',
    resultTitle: 'Result',
    resultSubtitle: 'Final practical outcome',
    precautionsTitle: 'Precautions',
    precautionsSubtitle: 'Important instructions',
    vivaTitle: 'Viva Questions',
    vivaSubtitle: 'Prepare for assessment',
  );

  // Headings are the website's own Urdu labels (LABELS.ur).
  static const urdu = _SectionLabels(
    objectivesTitle: 'مقاصد',
    objectivesSubtitle: 'آپ کیا سیکھیں گے',
    apparatusTitle: 'آلات و مواد',
    apparatusSubtitle: 'مطلوبہ سامان',
    theoryTitle: 'نظریہ',
    theorySubtitle: 'سائنسی تصور کو سمجھیں',
    procedureTitle: 'طریقہ کار',
    procedureSubtitle: 'ہر مرحلہ احتیاط سے کریں',
    observationsTitle: 'مشاہدات',
    observationsSubtitle: 'آپ کو کیا نظر آنا چاہیے',
    resultTitle: 'نتیجہ',
    resultSubtitle: 'پریکٹیکل کا حتمی نتیجہ',
    precautionsTitle: 'احتیاطی تدابیر',
    precautionsSubtitle: 'اہم ہدایات',
    vivaTitle: 'زبانی سوالات',
    vivaSubtitle: 'جانچ کی تیاری کریں',
  );
}

class _LabHeader extends StatelessWidget {
  const _LabHeader({
    required this.practical,
    required this.content,
    required this.subjectColor,
    required this.urdu,
    required this.translating,
    required this.onLanguageChanged,
    required this.isCompleted,
    required this.result,
  });

  final StudentPractical practical;
  final PracticalContent content;
  final Color subjectColor;
  final bool urdu;
  final bool translating;
  final void Function({required bool urdu}) onLanguageChanged;
  final bool isCompleted;
  final SavedResult? result;

  @override
  Widget build(BuildContext context) {
    final displayedTitle =
    content.title.trim().isNotEmpty
        ? content.title
        : practical.practicalTitle;

    final displayedSubject =
    content.subject.trim().isNotEmpty
        ? content.subject
        : practical.subject;

    // Exact website wording: "{subject} • Class 9 Sindh Board".
    final badgeText = displayedSubject.isEmpty
        ? 'Class 9 Sindh Board'
        : '$displayedSubject • Class 9 Sindh Board';

    // Website: Best: {bestScore}/{maxScore}; for older results without a
    // saved Unity result, "Score: {marks}/100".
    String? scoreText;
    if (result != null) {
      scoreText = 'Best: ${result!.bestScore}/${result!.maxScore}';
    } else if (isCompleted && practical.marksObtained != null) {
      scoreText = 'Score: ${practical.marksObtained!.round()}/100';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            subjectColor,
            AppColors.secondary,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: subjectColor.withValues(
              alpha: 0.20,
            ),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          // Subject • Class 9 Sindh Board badge + the website's
          // English / اردو toggle.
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
                  color: Colors.white.withValues(
                    alpha: 0.20,
                  ),
                  borderRadius:
                  BorderRadius.circular(14),
                ),
                child: Text(
                  badgeText,
                  style:
                  AppTextStyles.labelSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                  ),
                ),
              ),
              _LanguageToggle(
                urdu: urdu,
                translating: translating,
                onChanged: onLanguageChanged,
              ),
            ],
          ),

          const SizedBox(height: 8),

          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Directionality(
              textDirection:
              urdu ? TextDirection.rtl : TextDirection.ltr,
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  displayedTitle,
                  style:
                  AppTextStyles.headingSmall.copyWith(
                    color: Colors.white,
                    height: urdu ? 1.7 : 1.25,
                    fontSize: urdu ? 20 : 17,
                  ),
                ),
              ),
            ),
          ),

          if (isCompleted || scoreText != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (isCompleted)
                  const _HeroBadge(
                    icon: Icons.check_circle_outline_rounded,
                    text: 'Completed',
                    color: Color(0xFF22C55E),
                  ),
                if (scoreText != null)
                  _HeroBadge(
                    icon: Icons.emoji_events_outlined,
                    text: scoreText,
                    color: const Color(0xFFF59E0B),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Website language switch: English / اردو pill.
class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle({
    required this.urdu,
    required this.translating,
    required this.onChanged,
  });

  final bool urdu;
  final bool translating;
  final void Function({required bool urdu}) onChanged;

  Widget _option(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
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

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.20),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _option('English', !urdu, () => onChanged(urdu: false)),
              _option('اردو', urdu, () => onChanged(urdu: true)),
            ],
          ),
        ),
        // Urdu is prepared in the background; until it arrives the
        // English text is shown for any field not yet translated.
        if (translating) ...[
          const SizedBox(width: 8),
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
        ],
      ],
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            text,
            style: AppTextStyles.labelSmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Website "Your Progress" card: star row, task progress and best score.
class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.result,
    required this.scorePercent,
  });

  final SavedResult? result;
  final int? scorePercent;

  static const Color _green = Color(0xFF16A34A);

  Widget _bar(int percent) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: LinearProgressIndicator(
        value: (percent / 100).clamp(0.0, 1.0),
        minHeight: 8,
        color: _green,
        backgroundColor: _green.withValues(alpha: 0.16),
      ),
    );
  }

  Widget _row(BuildContext context, String left, String right) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            left,
            style: AppTextStyles.bodySmall.copyWith(
              color: theme.colorScheme.onSurface,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          right,
          style: AppTextStyles.bodySmall.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final saved = result;

    final taskPercent = saved != null ? saved.taskPercent : 100;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF16A34A).withValues(alpha: 0.10)
            : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? const Color(0xFF16A34A).withValues(alpha: 0.35)
              : const Color(0xFFBBF7D0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Progress',
            style: AppTextStyles.headingSmall.copyWith(
              color: isDark
                  ? const Color(0xFF86EFAC)
                  : const Color(0xFF14532D),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),

          if (saved != null) ...[
            Wrap(
              spacing: 2,
              runSpacing: 2,
              children: [
                for (var i = 0; i < saved.totalTasks; i++)
                  Icon(
                    Icons.star_rounded,
                    size: 24,
                    color: i < saved.bestStars
                        ? const Color(0xFFFBBF24)
                        : const Color(0xFFD1D5DB),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          _row(
            context,
            saved != null
                ? 'Tasks (${saved.bestStars}/${saved.totalTasks})'
                : 'Completion',
            '$taskPercent%',
          ),
          const SizedBox(height: 7),
          _bar(taskPercent),

          if (scorePercent != null) ...[
            const SizedBox(height: 14),
            _row(
              context,
              'Best score',
              saved != null
                  ? '${saved.bestScore}/${saved.maxScore}'
                  : '$scorePercent/100',
            ),
            const SizedBox(height: 7),
            _bar(scorePercent!),
          ],
        ],
      ),
    );
  }
}

class _BackToLabsLink extends StatelessWidget {
  const _BackToLabsLink({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).maybePop(),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 6,
          horizontal: 4,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.arrow_back_rounded,
              size: 17,
              color: color,
            ),
            const SizedBox(width: 6),
            Text(
              'Back to Virtual Labs',
              style: AppTextStyles.labelMedium.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoContentBanner extends StatelessWidget {
  const _NoContentBanner({this.urdu = false});

  final bool urdu;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFFDE68A),
        ),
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
              urdu
                  ? 'آپ کے استاد/ایڈمن نے ابھی تک اس پریکٹیکل کا تفصیلی '
                  'مواد شامل نہیں کیا۔ براہ کرم بعد میں دوبارہ چیک کریں، '
                  'یا براہ راست VR پریکٹیکل شروع کریں۔'
                  : "Your teacher/admin hasn't added the "
                  'detailed content for this practical yet. '
                  'Please check back later, or start the VR '
                  'practical directly.',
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

class _ExpandableSection extends StatelessWidget {
  const _ExpandableSection({
    required this.title,
    required this.subtitle,
    required this.iconSvg,
    required this.color,
    required this.isExpanded,
    required this.onTap,
    required this.child,
  });

  final String title;
  final String subtitle;
  final String iconSvg;
  final Color color;
  final bool isExpanded;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark =
        theme.brightness == Brightness.dark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isExpanded
              ? color.withValues(alpha: 0.35)
              : theme.dividerColor,
          width: isExpanded ? 1.3 : 1,
        ),
        boxShadow: [
          if (isExpanded)
            BoxShadow(
              color: color.withValues(
                alpha: isDark ? 0.12 : 0.08,
              ),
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
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(
                        milliseconds: 220,
                      ),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: color.withValues(
                          alpha: isExpanded
                              ? 0.16
                              : 0.09,
                        ),
                        borderRadius:
                        BorderRadius.circular(12),
                      ),
                      child: LucideDoodleIcon(
                        svg: iconSvg,
                        size: 18,
                        color: color,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTextStyles
                                .headingSmall
                                .copyWith(
                              color: theme
                                  .colorScheme.onSurface,
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: AppTextStyles
                                .bodySmall
                                .copyWith(
                              color: theme.colorScheme
                                  .onSurfaceVariant,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),

                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(
                        milliseconds: 220,
                      ),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: color,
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
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(
              width: double.infinity,
            ),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(
                12,
                0,
                12,
                14,
              ),
              child: Column(
                children: [
                  Divider(
                    color: color.withValues(
                      alpha: 0.15,
                    ),
                  ),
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

class _ParagraphContent extends StatelessWidget {
  const _ParagraphContent({
    required this.text,
    this.emphasize = false,
  });

  final String text;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        text,
        style:
        AppTextStyles.bodyMedium.copyWith(
          color: theme.colorScheme.onSurface,
          height: 1.6,
          fontWeight:
          emphasize ? FontWeight.w700 : null,
        ),
      ),
    );
  }
}

class _BulletContent extends StatelessWidget {
  const _BulletContent({
    required this.items,
    required this.iconSvg,
    required this.color,
  });

  final List<String> items;
  final String iconSvg;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: List.generate(
        items.length,
            (index) {
          return Padding(
            padding: EdgeInsets.only(
              bottom:
              index == items.length - 1 ? 0 : 12,
            ),
            child: Row(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                  const EdgeInsets.only(top: 2),
                  child: LucideDoodleIcon(
                    svg: iconSvg,
                    size: 18,
                    color: color,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    items[index],
                    style:
                    AppTextStyles.bodyMedium.copyWith(
                      color:
                      theme.colorScheme.onSurface,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Matches the website's Apparatus & Materials grid exactly: a
/// 2-column layout of small gray pills, each with a colored dot and
/// the item name (`grid-cols-2 gap-3` / `bg-gray-50 rounded-lg` in
/// StudentPracticalDetail.tsx).
class _ApparatusGridContent extends StatelessWidget {
  const _ApparatusGridContent({
    required this.items,
    required this.color,
  });

  final List<String> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];

    for (var i = 0; i < items.length; i += 2) {
      final hasSecond = i + 1 < items.length;

      rows.add(
        Padding(
          padding: EdgeInsets.only(
            bottom: i + 2 >= items.length ? 0 : 10,
          ),
          child: Row(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ApparatusPill(
                  text: items[i],
                  color: color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: hasSecond
                    ? _ApparatusPill(
                  text: items[i + 1],
                  color: color,
                )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }

    return Column(children: rows);
  }
}

class _ApparatusPill extends StatelessWidget {
  const _ApparatusPill({
    required this.text,
    required this.color,
  });

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style:
              AppTextStyles.bodySmall.copyWith(
                color: theme.colorScheme.onSurface,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NumberedContent extends StatelessWidget {
  const _NumberedContent({
    required this.items,
    required this.color,
  });

  final List<String> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: List.generate(
        items.length,
            (index) {
          return Padding(
            padding: EdgeInsets.only(
              bottom:
              index == items.length - 1 ? 0 : 14,
            ),
            child: Row(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(
                      alpha: 0.12,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${index + 1}',
                    style:
                    AppTextStyles.labelMedium.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    items[index],
                    style:
                    AppTextStyles.bodyMedium.copyWith(
                      color:
                      theme.colorScheme.onSurface,
                      height: 1.55,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _VivaQuestionsContent extends StatefulWidget {
  const _VivaQuestionsContent({
    required this.questions,
  });

  final List<VivaQuestion> questions;

  @override
  State<_VivaQuestionsContent> createState() {
    return _VivaQuestionsContentState();
  }
}

class _VivaQuestionsContentState
    extends State<_VivaQuestionsContent> {
  final Set<int> _openedAnswers = {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: List.generate(
        widget.questions.length,
            (index) {
          final question = widget.questions[index];

          final isOpened =
          _openedAnswers.contains(index);

          return Container(
            margin: EdgeInsets.only(
              bottom:
              index == widget.questions.length - 1
                  ? 0
                  : 10,
            ),
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? AppColors.darkSurfaceSoft
                  : AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.dividerColor,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () {
                  setState(() {
                    if (isOpened) {
                      _openedAnswers.remove(index);
                    } else {
                      _openedAnswers.add(index);
                    }
                  });
                },
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 27,
                            height: 27,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.secondary
                                  .withValues(
                                alpha: 0.12,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${index + 1}',
                              style: AppTextStyles
                                  .labelSmall
                                  .copyWith(
                                color:
                                AppColors.secondary,
                                fontWeight:
                                FontWeight.w800,
                              ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: Text(
                              question.question,
                              style: AppTextStyles
                                  .bodyMedium
                                  .copyWith(
                                color: theme.colorScheme
                                    .onSurface,
                                fontWeight:
                                FontWeight.w600,
                              ),
                            ),
                          ),

                          Icon(
                            isOpened
                                ? Icons
                                .visibility_off_outlined
                                : Icons
                                .visibility_outlined,
                            color: AppColors.secondary,
                            size: 21,
                          ),
                        ],
                      ),

                      if (isOpened) ...[
                        const SizedBox(height: 12),
                        Padding(
                          padding:
                          const EdgeInsets.only(
                            left: 37,
                          ),
                          child: Container(
                            width: double.infinity,
                            padding:
                            const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: AppColors.secondary
                                  .withValues(
                                alpha: 0.07,
                              ),
                              borderRadius:
                              BorderRadius.circular(
                                13,
                              ),
                            ),
                            child: Text(
                              question.answer,
                              style: AppTextStyles
                                  .bodyMedium
                                  .copyWith(
                                color: theme.colorScheme
                                    .onSurface,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LaunchBar extends StatelessWidget {
  const _LaunchBar({
    required this.subjectColor,
    required this.buttonText,
    required this.buttonIcon,
    required this.isLaunching,
    required this.onLaunch,
  });

  final Color subjectColor;
  final String buttonText;
  final IconData buttonIcon;
  final bool isLaunching;
  final VoidCallback onLaunch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          9,
          AppSpacing.screenPadding,
          11,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: theme.dividerColor,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: theme.brightness ==
                    Brightness.dark
                    ? 0.22
                    : 0.08,
              ),
              blurRadius: 22,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: Container(
          width: double.infinity,
          height: 46,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                subjectColor,
                AppColors.secondary,
              ],
            ),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: subjectColor.withValues(
                  alpha: 0.24,
                ),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ElevatedButton.icon(
            onPressed:
            isLaunching ? null : onLaunch,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: Colors.white,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius:
                BorderRadius.circular(15),
              ),
            ),
            icon: isLaunching
                ? const SizedBox(
              width: 16,
              height: 16,
              child:
              CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
                : Icon(
              buttonIcon,
              color: Colors.white,
              size: 18,
            ),
            label: Text(
              isLaunching
                  ? 'Opening Virtual Lab...'
                  : buttonText,
              style: AppTextStyles.buttonSmall,
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.subjectColor});

  final Color subjectColor;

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
            child: Align(
              alignment: Alignment.centerLeft,
              child: _BackToLabsLink(
                color: subjectColor,
              ),
            ),
          ),
          const Expanded(
            child: Center(
              child: CircularProgressIndicator(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissingContentView extends StatelessWidget {
  const _MissingContentView({
    required this.practical,
    required this.subjectColor,
  });

  final StudentPractical practical;
  final Color subjectColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: 8,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _BackToLabsLink(
                color: subjectColor,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(
                  AppSpacing.screenPadding,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        color: subjectColor
                            .withValues(
                          alpha: 0.11,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: subjectLabIcon(
                          practical.subject,
                          size: 50,
                          color: subjectColor,
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    Text(
                      'Practical guide unavailable',
                      textAlign: TextAlign.center,
                      style: AppTextStyles
                          .headingMedium
                          .copyWith(
                        color: theme.colorScheme
                            .onSurface,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'The written guide for ${practical.practicalTitle} could not be matched. You may still open the assigned virtual lab.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium
                          .copyWith(
                        color: theme.colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.subjectColor,
  });

  final String message;
  final Color subjectColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: 8,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _BackToLabsLink(
                color: subjectColor,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(
                  AppSpacing.screenPadding,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 60,
                      color: AppColors.error,
                    ),

                    const SizedBox(height: 18),

                    Text(
                      'Unable to load practical',
                      textAlign: TextAlign.center,
                      style: AppTextStyles
                          .headingMedium
                          .copyWith(
                        color: theme.colorScheme
                            .onSurface,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium
                          .copyWith(
                        color: theme.colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
