import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where the app should open after it starts.
enum SessionDestination { none, student, teacher }

/// Persistent login.
///
/// Firebase Authentication keeps a signed-in user on the phone (it
/// survives closing the app and removing it from recent apps). What was
/// missing was the app USING that session at start-up: the splash screen
/// always opened role selection. [restore] finds the signed-in user and
/// the splash opens the right portal directly.
///
/// Rules:
///  * the user is only signed out by **Log Out** in Settings — or when the
///    account itself is gone / disabled / blocked by an administrator;
///  * nothing slow or network-dependent can sign the user out: when a check
///    can't be completed (offline, timeout) the session is kept.
///
/// Every decision is printed with the `SESSION:` prefix in the debug
/// console, so a problem can be traced.
class SessionService {
  SessionService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _auth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static const String _uidKey = 'session_uid';
  static const String _roleKey = 'session_role';

  /// Firebase error codes that mean the account is really gone / revoked
  /// (as opposed to a passing network problem).
  static const Set<String> _revokedCodes = {
    'user-disabled',
    'user-not-found',
    'user-token-expired',
    'invalid-user-token',
  };

  /// Everything [restore] decided, in order (shown on the splash screen in
  /// debug builds so it can be read without a computer).
  static final List<String> history = <String>[];

  static void _log(String message) {
    history.add(message);
    debugPrint('SESSION: $message');
  }

  // ============================================================
  // ROLE CACHE — opens the right portal instantly, even offline
  // ============================================================

  /// Remembers which portal this account belongs to. Called after a
  /// successful sign-in.
  static Future<void> remember(String uid, String role) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_uidKey, uid);
      await prefs.setString(_roleKey, role.trim().toLowerCase());
      _log('remembered $role for $uid');
    } catch (error) {
      _log('could not save the session: $error');
    }
  }

  /// Forgets the cached role (called on sign-out).
  static Future<void> forget() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_uidKey);
      await prefs.remove(_roleKey);
    } catch (_) {
      // Non-critical.
    }
  }

  Future<String?> _cachedRole(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Only trust the cache for the SAME account.
      if (prefs.getString(_uidKey) != uid) return null;

      return prefs.getString(_roleKey);
    } catch (_) {
      return null;
    }
  }

  static SessionDestination? _destinationFor(String? role) {
    switch (role) {
      case 'student':
        return SessionDestination.student;
      case 'teacher':
        return SessionDestination.teacher;
    }
    return null;
  }

  // ============================================================
  // RESTORE
  // ============================================================

  /// Decides where to open the app. Never throws.
  Future<SessionDestination> restore() async {
    try {
      // After Firebase.initializeApp the persisted user is already known.
      var user = _auth.currentUser;
      _log('currentUser at start: ${user?.uid ?? 'none'}');

      if (user == null) {
        // Give the first auth event a moment, just in case.
        try {
          user = await _auth
              .authStateChanges()
              .first
              .timeout(const Duration(milliseconds: 1500));
        } catch (_) {
          user = _auth.currentUser;
        }

        _log('user after auth event: ${user?.uid ?? 'none'}');
      }

      if (user == null) {
        await forget();
        _log('nobody is signed in -> role selection');
        return SessionDestination.none;
      }

      // ---- fast path: the portal remembered at sign-in ----------------
      final cached = _destinationFor(await _cachedRole(user.uid));

      if (cached != null) {
        _log('opening the remembered portal: $cached');
        // Checks that could sign the user out run AFTER the app opens, so
        // a slow or missing network can never block (or undo) the login.
        unawaited(_validateInBackground(user));
        return cached;
      }

      // ---- no cache (signed in before this feature, or app data was
      // cleared): work the portal out from the profile ------------------
      if (!await _isUsable(user)) {
        return SessionDestination.none;
      }

      final account = await _resolveAccount(user.uid);
      _log('profile role: ${account.role}, '
          'password change pending: ${account.passwordChangePending}');

      if (account.passwordChangePending) {
        // Schools give new accounts a starting password that must be
        // changed first — the sign-in screen enforces it.
        return SessionDestination.none;
      }

      final destination = _destinationFor(account.role);

      if (destination != null) {
        await remember(user.uid, account.role!);
        return destination;
      }

      if (account.role == null) {
        _log('role unknown -> role selection (user stays signed in)');
        return SessionDestination.none;
      }

      // e.g. an admin / organization account: not for this app.
      _log('role "${account.role}" is not allowed in the app -> signing out');
      await _signOut();
      return SessionDestination.none;
    } catch (error) {
      _log('restore failed: $error');
      return SessionDestination.none;
    }
  }

  /// Is the account still usable (not deleted / disabled / blocked)?
  /// Network trouble counts as usable.
  Future<bool> _isUsable(User user) async {
    try {
      await user.getIdToken();
    } on FirebaseAuthException catch (error) {
      if (_revokedCodes.contains(error.code)) {
        _log('account revoked (${error.code}) -> signing out');
        await _signOut();
        return false;
      }
    } catch (_) {
      // Offline etc. — keep the session.
    }

    if (await _isBlocked(user.email)) {
      _log('account is blocked -> signing out');
      await _signOut();
      return false;
    }

    return true;
  }

  /// After the portal has opened: sign the user out only for a real reason,
  /// so the NEXT launch lands on role selection.
  Future<void> _validateInBackground(User user) async {
    try {
      if (!await _isUsable(user)) return;

      final account = await _resolveAccount(user.uid);

      if (account.role != null && _destinationFor(account.role) == null) {
        _log('role "${account.role}" is not allowed in the app');
        await _signOut();
      } else if (account.passwordChangePending) {
        await forget();
      }
    } catch (_) {
      // Never let a background check disturb the session.
    }
  }

  /// The account's role (and whether it still has to change its starting
  /// password), from the profile document.
  Future<({String? role, bool passwordChangePending})> _resolveAccount(
      String uid,
      ) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 6));

      final data = snapshot.data();

      if (snapshot.exists && data != null) {
        final role = data['role']?.toString().trim().toLowerCase();

        if (role != null && role.isNotEmpty) {
          return (
          role: role,
          passwordChangePending: data['passwordChanged'] == false,
          );
        }
      }
    } catch (error) {
      _log('could not read the profile: $error');
    }

    return (role: null, passwordChangePending: false);
  }

  Future<bool> _isBlocked(String? email) async {
    final normalized = (email ?? '').trim().toLowerCase();

    if (normalized.isEmpty) return false;

    try {
      final snapshot = await _firestore
          .collection('blockedAccounts')
          .where('email', isEqualTo: normalized)
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 4));

      return snapshot.docs.isNotEmpty;
    } catch (_) {
      return false; // like the website: if it can't be read, don't block
    }
  }

  Future<void> _signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {}

    await forget();
  }
}
