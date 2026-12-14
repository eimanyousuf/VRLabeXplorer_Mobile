import 'package:flutter/material.dart';

import '../constants/app_urls.dart';

/// Ported 1:1 from the website's `PracticalIllustration.tsx`.
///
/// Shows a real lab photo thumbnail ONLY for the practicals that have an
/// actual Unity VR scenario built (see [_kPhotoOverrides] below). Every
/// other practical renders nothing here (no placeholder, no generic
/// illustration) — matching the website exactly.
///
/// Sizing uses a real 4:3 aspect-ratio box, like a normal card thumbnail,
/// instead of a fixed pixel height stretched across the full card width.
///
/// NOTE: 3 practicals were renamed on the backend. [_kPhotoOverrides] below
/// matches by exact (normalized) title, so both the OLD and NEW titles are
/// listed for those 3 practicals, pointing at the same photo file — this
/// way the image shows correctly whichever title is currently saved in
/// Firestore, and nothing breaks if a title is ever reverted.
class PracticalIllustration extends StatelessWidget {
  const PracticalIllustration({
    super.key,
    required this.title,
    this.borderRadius = const BorderRadius.vertical(
      top: Radius.circular(25),
    ),
  });

  final String title;
  final BorderRadius borderRadius;

  // Exact title -> photo path (relative to the website's public root).
  // Match is case/whitespace-insensitive.
  static const List<List<String>> _kPhotoOverrides = [
    // Microscope cells practical (old title + new/renamed title).
    [
      "examination under the microscope an animal cell (frog's blood cells) and a plant cell (epidermal cells of onion)",
      '/practical-photos/microscope-cells.jpg',
    ],
    [
      "examination under the microscope an animal cell (frog's blood cells using an appropriate temporary staining technique, such as methylene blue or ringer's solution)",
      '/practical-photos/microscope-cells.jpg',
    ],

    // Separate mixture of sand & iron filings practical (dedicated photo —
    // both spelling variants covered, plus the older generic-title
    // version).
    [
      'separate the given mixture by physical method',
      '/practical-photos/separate-mixture-sand-iron.jpg',
    ],
    [
      'separate the given mixture of sand and iron filling by physical method',
      '/practical-photos/separate-mixture-sand-iron.jpg',
    ],
    [
      'separate the given mixture of sand and iron filings by physical method',
      '/practical-photos/separate-mixture-sand-iron.jpg',
    ],

    // Miscible/immiscible practical (not renamed).
    [
      'demonstrate that miscible liquids dissolve in each other and immiscible liquids do not',
      '/practical-photos/miscible-immiscible.jpg',
    ],

    // Food tests (Benedict's test etc.) — keeps its own shared photo.
    [
      "food tests: benedict's test for reducing sugar, iodine test for starch, spot and emulsion tests for fat and burette test for protein",
      '/practical-photos/food-tests.jpg',
    ],

    // Iodine test for starch practical (dedicated photo now — both title
    // variants covered).
    [
      'iodine test for starch (non reducing agent)',
      '/practical-photos/iodine-starch-test.jpg',
    ],
    [
      'iodine test for starch (non-reducing substance)',
      '/practical-photos/iodine-starch-test.jpg',
    ],

    // Physics: Archimedes' principle — density of a body heavier than
    // water, using the digital hanging scale + weight illustration.
    [
      "find the density of a body heavier than water by archimede's principle",
      '/practical-photos/digital-scale-weight.jpg',
    ],

    // Physics: density of a liquid using a 5ml syringe (instead of a
    // density bottle) — using the syringe + beaker illustration.
    [
      'to find the density of a liquid using a 5ml syringe (instead of density bottle)',
      '/practical-photos/syringe-fill-beaker.jpg',
    ],
  ];

  static String _normalize(String title) {
    return title.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  static String? _photoOverrideFor(String title) {
    final normalized = _normalize(title);

    for (final entry in _kPhotoOverrides) {
      if (_normalize(entry[0]) == normalized) {
        return entry[1];
      }
    }

    return null;
  }

  /// True if [title] has a matching real lab photo. Lets callers choose
  /// a fallback (e.g. a subject-color icon tile) instead of leaving
  /// blank space when there's no photo for a given practical.
  static bool hasPhotoOverride(String title) => _photoOverrideFor(title) != null;

  @override
  Widget build(BuildContext context) {
    final relativePath = _photoOverrideFor(title);

    // No Unity scenario for this practical — show nothing, same as the
    // website's `PracticalIllustration` returning null.
    if (relativePath == null) {
      return const SizedBox.shrink();
    }

    final photoUrl = AppUrls.resolveWebsiteUrl(relativePath);

    return ClipRRect(
      borderRadius: borderRadius,
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Image.network(
          photoUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            if (progress == null) {
              return child;
            }

            return ColoredBox(
              color: Colors.black.withValues(alpha: 0.04),
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            // Matches the website's silent-failure behavior — if the
            // photo can't load, nothing renders rather than a broken
            // image icon.
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
