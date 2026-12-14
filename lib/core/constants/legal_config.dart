/// One place for every value the Privacy Policy and Account Deletion
/// screens show — a port of the website's `src/utils/legalConfig.ts`.
/// Edit ONLY this file when the contact address, operator name or date
/// changes (keep it in step with the website's file).
class LEGAL {
  const LEGAL._();

  /// Exact app name as it appears on Google Play.
  static const String appName = 'VRLabXplorer';

  /// Who runs the platform (shown on the Privacy Policy).
  static const String operatorName =
      'the VRLabXplorer project team, Department of Computer Science and '
      'Software Engineering, Jinnah University for Women, Karachi, Pakistan';

  /// Public privacy / support contact.
  ///
  /// ⚠️ The website's updated `legalConfig.ts` currently holds the
  /// placeholder `CHANGE_ME@example.com`. Keep this value in step with the
  /// REAL address you put there before publishing.
  static const String privacyEmail = 'vrlabexplorer@gmail.com';

  /// Website: `isPlaceholderEmail()` — true while the address is still the
  /// `CHANGE_ME…` placeholder.
  static bool get isPlaceholderEmail => privacyEmail.startsWith('CHANGE_ME');

  /// Update this whenever the policy text changes.
  static const String lastUpdated = '9 December 2026';

  /// How many days we promise to finish a verified deletion request in.
  static const int deletionTargetDays = 30;
}
