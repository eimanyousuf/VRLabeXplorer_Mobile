/// Scoring configuration for the Unity VR labs — a port of the website's
/// `src/app/config/practicalConfig.ts`.
///
/// Every VR lab is identified by the BUILD FOLDER name inside its scenario
/// link, e.g. `/vr-scenarios/biology-lab-1-ready/BioLab1/index.html`
/// -> `BioLab1`. One task = one star = [kPointsPerTask] points.
///
/// `tasks` must match the website's config (and the backend's `LAB_TASKS`)
/// exactly; `scoring: false` means the lab is still an old build that
/// doesn't report a result.
class LabConfig {
  const LabConfig({required this.tasks, required this.scoring});

  final int tasks;
  final bool scoring;
}

const Map<String, LabConfig> kLabConfig = {
  // Biology
  'BioLab1': LabConfig(tasks: 8, scoring: true), // animal cell (frog's blood)
  'BioLab2': LabConfig(tasks: 3, scoring: true), // iodine test for starch
  // Chemistry
  'ChemLab1': LabConfig(tasks: 5, scoring: true), // sand & iron filings
  'ChemLab2': LabConfig(tasks: 5, scoring: true), // miscible / immiscible
  // Physics
  'PhysLab1': LabConfig(tasks: 7, scoring: true), // Archimedes' principle
  'PhysLab2': LabConfig(tasks: 7, scoring: true), // density with a syringe
};

const int kPointsPerTask = 10;

final RegExp _labKeyPattern =
RegExp(r'/((?:Bio|Chem|Phys)Lab\d+)/', caseSensitive: false);

/// "/vr-scenarios/biology-lab-1-ready/BioLab1/index.html" -> "BioLab1"
String? labKeyFromUrl(String? url) {
  final match = _labKeyPattern.firstMatch(url ?? '');
  if (match == null) return null;

  final found = match.group(1)!.toLowerCase();

  for (final key in kLabConfig.keys) {
    if (key.toLowerCase() == found) return key;
  }

  return null;
}

LabConfig? getLabConfig(String? url) {
  final key = labKeyFromUrl(url);
  return key == null ? null : kLabConfig[key];
}
