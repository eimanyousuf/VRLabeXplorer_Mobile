import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The PUBLIC half of the account-deletion flow — a port of
/// `submitDeletionRequest()` / `isValidEmail()` in the website's
/// `accountDeletionService.ts`.
///
/// It only stores a PENDING request in the `deletionRequests` collection.
/// Nothing is deleted here: an administrator first confirms the requester
/// owns the account (by emailing the registered address — the password is
/// never requested) and then deletes the account from the website's Admin
/// panel (login + profile + linked records). That admin step is a web-only
/// tool, so the app has nothing more to do after the request is stored.
class AccountDeletionService {
  AccountDeletionService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const String _requestsCollection = 'deletionRequests';

  /// Website: `COOLDOWN_KEY` / `COOLDOWN_MS` (one request per minute).
  static const String _cooldownKey = 'vrlx_delete_request_at';
  static const int _cooldownMs = 60000;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Website: `isValidEmail`.
  static bool isValidEmail(String value) {
    final v = value.trim();
    return v.length >= 6 && v.length <= 254 && _emailPattern.hasMatch(v);
  }

  /// True when a request was sent less than a minute ago.
  Future<bool> isInCooldown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt(_cooldownKey) ?? 0;

      return DateTime.now().millisecondsSinceEpoch - last < _cooldownMs;
    } catch (_) {
      return false; // storage unavailable — ignore (as on the website)
    }
  }

  Future<void> _markSent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_cooldownKey, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {
      // ignore
    }
  }

  /// Stores a PENDING request. Throws on failure (the screen shows the
  /// website's "We couldn't send your request…" message).
  Future<void> submitDeletionRequest({
    required String email,
    String? name,
    String? note,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    if (!isValidEmail(cleanEmail)) {
      throw const FormatException('Please enter a valid email address.');
    }

    String limit(String? value, int max) {
      final text = (value ?? '').trim();
      return text.length > max ? text.substring(0, max) : text;
    }

    final cleanName = limit(name, 100);
    final cleanNote = limit(note, 1000);

    final data = <String, dynamic>{
      'email': cleanEmail,
      'status': 'pending',
      // Website writes 'web'; the admin inbox doesn't depend on it.
      'source': 'mobile',
      'createdAt': FieldValue.serverTimestamp(),
      if (cleanName.isNotEmpty) 'name': cleanName,
      if (cleanNote.isNotEmpty) 'note': cleanNote,
    };

    // A write that can't reach the server would otherwise wait forever.
    await _firestore
        .collection(_requestsCollection)
        .add(data)
        .timeout(const Duration(seconds: 25));

    await _markSent();
  }
}
