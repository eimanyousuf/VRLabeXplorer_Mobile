import 'package:flutter/material.dart';

import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/lucide_doodle_icons.dart';
import '../../core/widgets/website_floating_doodles.dart';
import 'subject_lab_screen.dart';

/// Virtual Labs hub — the "Labs" bottom-tab screen.
///
/// Ported from the website's `StudentVirtualLabsHub.tsx`: pick one of
/// three lab "worlds" (Physics / Chemistry / Biology), each with its own
/// color identity and one-line pitch, then hand off to that subject's
/// practicals screen. No sidebar — this sits inside the app's existing
/// bottom navigation bar instead of the website's `StudentNav`.
class StudentLabsScreen extends StatelessWidget {
  const StudentLabsScreen({super.key});

  static const List<_HubLab> _labs = [
    _HubLab(
      subject: LabSubject.physics,
      title: 'Physics Lab',
      tagline: "Forces, motion & energy — bend the rules of reality",
      icon: Icons.bolt_rounded,
      gradient: [Color(0xFF3B82F6), Color(0xFF6366F1)], // blue-500 -> indigo-500
    ),
    _HubLab(
      subject: LabSubject.chemistry,
      title: 'Chemistry Lab',
      tagline: 'Mix, react & transform — where reactions come alive',
      icon: Icons.science_rounded,
      gradient: [Color(0xFFF97316), Color(0xFFEC4899)], // orange-500 -> pink-500
    ),
    _HubLab(
      subject: LabSubject.biology,
      title: 'Biology Lab',
      tagline: 'Cells, life & nature — explore what makes things tick',
      icon: Icons.biotech_rounded,
      gradient: [Color(0xFF10B981), Color(0xFF14B8A6)], // emerald-500 -> teal-500
    ),
  ];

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
            mascotColor: kMascotColorBlue,
            // Approximates the website's hub backdrop: blue-50 via
            // purple-50/30 to indigo-50.
            lightGradientColors: const [
              Color(0xFFEFF6FF), // blue-50
              Color(0xFFF6F1FE), // purple-50 @ ~30%
              Color(0xFFEEF2FF), // indigo-50
            ],
          ),
        ),
        SafeArea(
          bottom: false,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 130),
            children: [
              const _HubHeader(),
              const SizedBox(height: 26),
              for (var i = 0; i < _labs.length; i++) ...[
                if (i > 0) const SizedBox(height: 16),
                _HubLabCard(lab: _labs[i]),
              ],
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }
}

class _HubLab {
  const _HubLab({
    required this.subject,
    required this.title,
    required this.tagline,
    required this.icon,
    required this.gradient,
  });

  final LabSubject subject;
  final String title;
  final String tagline;
  final IconData icon;
  final List<Color> gradient;
}

String _hubSubjectName(LabSubject subject) {
  switch (subject) {
    case LabSubject.physics:
      return 'Physics';
    case LabSubject.chemistry:
      return 'Chemistry';
    case LabSubject.biology:
      return 'Biology';
  }
}

class _HubHeader extends StatelessWidget {
  const _HubHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFFE0E7FF).withValues(alpha: 0.8),
            border: Border.all(color: const Color(0xFFC7D2FE)),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 14,
                color: Color(0xFF4338CA),
              ),
              const SizedBox(width: 6),
              Text(
                'Pick your lab, start exploring',
                style: AppTextStyles.labelSmall.copyWith(
                  color: const Color(0xFF4338CA),
                  fontWeight: FontWeight.w600,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Virtual Labs',
          textAlign: TextAlign.center,
          style: AppTextStyles.headingLarge.copyWith(
            color: const Color(0xFF312E81),
            fontWeight: FontWeight.w800,
            fontSize: 30,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          "Three worlds, one goal — get hands-on with science you can't touch in a textbook.",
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

class _HubLabCard extends StatelessWidget {
  const _HubLabCard({required this.lab});

  final _HubLab lab;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SubjectLabScreen(subject: lab.subject),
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
                // Ambient icon watermark, bottom-right.
                Positioned(
                  right: -16,
                  bottom: -16,
                  child: Transform.rotate(
                    angle: -12 * 3.1415926535 / 180,
                    child: subjectLabIcon(
                      _hubSubjectName(lab.subject),
                      size: 128,
                      color: Colors.black.withValues(alpha: 0.045),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top accent bar — same signature as the website's
                    // home-page cards.
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: lab.gradient,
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
                                colors: lab.gradient,
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: lab.gradient.last.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: subjectLabIcon(
                              _hubSubjectName(lab.subject),
                              size: 24,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            lab.title,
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
                              lab.tagline,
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
                                colors: lab.gradient,
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Enter lab',
                                  style: AppTextStyles.labelMedium.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 15,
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

