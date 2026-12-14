import 'package:flutter/material.dart';

import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/lucide_doodle_icons.dart';
import '../../core/widgets/website_floating_doodles.dart';
import '../../repositories/teacher_labs_repository.dart';
import 'teacher_biology_lab_screen.dart';
import 'teacher_chemistry_lab_screen.dart';
import 'teacher_physics_lab_screen.dart';

/// Virtual Labs hub — the Teacher portal's "Labs" bottom-tab screen.
///
/// Ported from the website's `TeacherVirtualLabsHub.tsx`: the lab cards
/// are filtered down to the teacher's own subject (read from their
/// profile), so a Physics teacher only sees the Physics Lab card, a
/// Chemistry teacher only the Chemistry Lab card and a Biology teacher
/// only the Biology Lab card. "View Lab Content" opens
/// [TeacherPhysicsLabScreen] / [TeacherChemistryLabScreen] /
/// [TeacherBiologyLabScreen].
///
/// Like the website, a profile that names no subject shows every lab.
class TeacherLabsScreen extends StatefulWidget {
  const TeacherLabsScreen({super.key, this.bottomSpace = 130});

  /// Room kept clear at the bottom for the floating bottom bar.
  final double bottomSpace;

  @override
  State<TeacherLabsScreen> createState() => _TeacherLabsScreenState();
}

class _TeacherLabsScreenState extends State<TeacherLabsScreen> {
  final TeacherLabsRepository _repository = TeacherLabsRepository();

  late Future<List<String>> _subjects = _repository.loadTeacherSubjects();

  void _retry() {
    setState(() {
      _subjects = _repository.loadTeacherSubjects();
    });
  }

  /// The labs this teacher may open, in the website's order.
  List<_LabConfig> _labsFor(List<String> teacherSubjects) {
    if (teacherSubjects.isEmpty) return _kLabs;

    return [
      for (final lab in _kLabs)
        if (teacherSubjects.contains(lab.subject)) lab,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Stack(
      children: [
        Positioned.fill(
          child: WebsiteFloatingDoodles(
            layout: kWebsiteDoodleLayout.take(11).toList(),
            isDark: isDark,
            baseOpacity: kDoodleBaseOpacityVisible,
            mascotColor: kMascotColorEmerald,
            // Website: from-emerald-50 via-teal-50 to-green-50.
            lightGradientColors: const [
              Color(0xFFECFDF5), // emerald-50
              Color(0xFFF0FDFA), // teal-50
              Color(0xFFF0FDF4), // green-50
            ],
          ),
        ),
        SafeArea(
          bottom: false,
          child: FutureBuilder<List<String>>(
            future: _subjects,
            builder: (context, snapshot) {
              final teacherSubjects = snapshot.data ?? const <String>[];
              final loading =
                  snapshot.connectionState != ConnectionState.done;
              final failed = snapshot.hasError;
              final labs = _labsFor(teacherSubjects);

              // Website: "Explore your {subject} virtual environments…"
              // only when the teacher has one subject.
              final subjectLabel =
              teacherSubjects.length == 1 ? teacherSubjects.first : null;

              return ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(20, 22, 20, widget.bottomSpace),
                children: [
                  _HubHeader(subject: subjectLabel),
                  const SizedBox(height: 26),
                  if (loading)
                    const _HubLoading()
                  else if (failed)
                    _HubMessage(
                      icon: Icons.cloud_off_rounded,
                      message: 'Unable to load your labs',
                      actionLabel: 'Try again',
                      onAction: _retry,
                    )
                  else if (labs.isEmpty)
                      _HubMessage(
                        icon: Icons.science_outlined,
                        message: 'No virtual lab is available for '
                            '${teacherSubjects.join(' & ')} yet.',
                      )
                    else
                      for (var i = 0; i < labs.length; i++) ...[
                        if (i > 0) const SizedBox(height: 18),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 380),
                            child: _LabCard(config: labs[i]),
                          ),
                        ),
                      ],
                  const SizedBox(height: 22),
                  const _FooterHint(),
                  const SizedBox(height: 12),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

const Color _kEmerald100 = Color(0xFFD1FAE5);
const Color _kEmerald200 = Color(0xFFA7F3D0);
const Color _kEmerald700 = Color(0xFF047857);
const Color _kEmerald900 = Color(0xFF064E3B);

/// Website: from-teal-500 to-green-600.
const List<Color> _kBiologyGradient = [
  Color(0xFF14B8A6), // teal-500
  Color(0xFF16A34A), // green-600
];

/// Website: from-emerald-500 to-teal-600.
const List<Color> _kPhysicsGradient = [
  Color(0xFF10B981), // emerald-500
  Color(0xFF0D9488), // teal-600
];

/// Website: from-green-500 to-emerald-600.
const List<Color> _kChemistryGradient = [
  Color(0xFF22C55E), // green-500
  Color(0xFF059669), // emerald-600
];

/// One lab card on the hub (the website's `LABS` entries).
class _LabConfig {
  const _LabConfig({
    required this.subject,
    required this.title,
    required this.tagline,
    required this.gradient,
    required this.openLab,
  });

  final String subject;
  final String title;
  final String tagline;
  final List<Color> gradient;
  final Widget Function() openLab;
}

/// Website order: Physics, Chemistry, Biology.
final List<_LabConfig> _kLabs = [
  _LabConfig(
    subject: 'Physics',
    title: 'Physics Lab',
    tagline: 'Forces, motion & energy — bend the rules of reality',
    gradient: _kPhysicsGradient,
    openLab: () => const TeacherPhysicsLabScreen(),
  ),
  _LabConfig(
    subject: 'Chemistry',
    title: 'Chemistry Lab',
    tagline: 'Mix, react & transform — where reactions come alive',
    gradient: _kChemistryGradient,
    openLab: () => const TeacherChemistryLabScreen(),
  ),
  _LabConfig(
    subject: 'Biology',
    title: 'Biology Lab',
    tagline: 'Cells, life & nature — explore what makes things tick',
    gradient: _kBiologyGradient,
    openLab: () => const TeacherBiologyLabScreen(),
  ),
];

class _HubHeader extends StatelessWidget {
  const _HubHeader({this.subject});

  /// The teacher's subject, when they have exactly one.
  final String? subject;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: _kEmerald100.withValues(alpha: 0.8),
            border: Border.all(color: _kEmerald200),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LucideDoodleIcon(
                svg: LucideDoodleSvg.sparkles,
                size: 15,
                color: _kEmerald700,
              ),
              const SizedBox(width: 6),
              Text(
                'Preview Student Environment',
                style: AppTextStyles.labelSmall.copyWith(
                  color: _kEmerald700,
                  fontWeight: FontWeight.w600,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Virtual Labs Hub',
          textAlign: TextAlign.center,
          style: AppTextStyles.headingLarge.copyWith(
            color: _kEmerald900,
            fontWeight: FontWeight.w800,
            fontSize: 30,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          subject == null
              ? 'Explore the virtual environments. Review practicals, '
              'details, and experiment setups.'
              : 'Explore your $subject virtual environments. '
              'Review assigned practicals and setups.',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(
            color: const Color(0xFF4B5563),
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _LabCard extends StatelessWidget {
  const _LabCard({required this.config});

  final _LabConfig config;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => config.openLab(),
            ),
          );
        },
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 22,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Stack(
              children: [
                // Ambient subject watermark, bottom-right.
                Positioned(
                  right: -16,
                  bottom: -16,
                  child: Transform.rotate(
                    angle: -12 * 3.1415926535 / 180,
                    child: subjectLabIcon(
                      config.subject,
                      size: 128,
                      color: Colors.black.withValues(alpha: 0.045),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top accent bar.
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: config.gradient,
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: config.gradient,
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: config.gradient.last
                                      .withValues(alpha: 0.35),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: subjectLabIcon(
                              config.subject,
                              size: 26,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            config.title,
                            style: AppTextStyles.headingSmall.copyWith(
                              color: const Color(0xFF111827),
                              fontWeight: FontWeight.w800,
                              fontSize: 19,
                            ),
                          ),
                          const SizedBox(height: 5),
                          SizedBox(
                            width: double.infinity,
                            height: 37,
                            child: Text(
                              config.tagline,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: const Color(0xFF6B7280),
                                height: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: config.gradient,
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'View Lab Content',
                                  style: AppTextStyles.labelMedium.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HubLoading extends StatelessWidget {
  const _HubLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Center(
        child: SizedBox(
          width: 32,
          height: 32,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: Color(0xFF059669),
          ),
        ),
      ),
    );
  }
}

class _HubMessage extends StatelessWidget {
  const _HubMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: _kEmerald100),
          ),
          child: Column(
            children: [
              Icon(icon, size: 44, color: const Color(0xFF6EE7B7)),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: const Color(0xFF4B5563),
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (actionLabel != null) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FooterHint extends StatelessWidget {
  const _FooterHint();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const LucideDoodleIcon(
          svg: LucideDoodleSvg.beaker,
          size: 14,
          color: Color(0xFF9CA3AF),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            'Teachers see assigned practicals and student view simulations',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(
              color: const Color(0xFF9CA3AF),
              fontSize: 11.5,
            ),
          ),
        ),
      ],
    );
  }
}
