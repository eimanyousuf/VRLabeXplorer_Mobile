import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'session_service.dart';

class AuthService {
  AuthService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  // Web/"server" OAuth client ID from Firebase (client_type: 3 in
  // google-services.json). Required so Android issues an ID token —
  // without it, googleAuth.idToken is always null and Firebase sign-in
  // silently fails.
  static const String _googleServerClientId =
      '463569384686-r5uejcvgp6qmein17tmp70494l4civee.apps.googleusercontent.com';

  bool _googleSignInInitialized = false;

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized) return;
    await _googleSignIn.initialize(serverClientId: _googleServerClientId);
    _googleSignInInitialized = true;
  }

  static const String _usersCollection = 'users';

  User? get currentUser => _firebaseAuth.currentUser;

  bool get isSignedIn => currentUser != null;

  Stream<User?> get authStateChanges {
    return _firebaseAuth.authStateChanges();
  }

  Stream<User?> get userChanges {
    return _firebaseAuth.userChanges();
  }

  Future<AuthUserData> signIn({
    required String email,
    required String password,
    required String selectedRole,
  }) async {
    final cleanEmail = email.trim();
    final cleanRole = _normalizeRole(selectedRole);

    if (cleanEmail.isEmpty) {
      throw const AuthServiceException(
        'Please enter your email address.',
      );
    }

    if (password.isEmpty) {
      throw const AuthServiceException(
        'Please enter your password.',
      );
    }

    if (cleanRole.isEmpty) {
      throw const AuthServiceException(
        'Please select a valid account role.',
      );
    }

    UserCredential credential;

    try {
      credential =
      await _firebaseAuth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
    } on FirebaseAuthException {
      rethrow;
    } catch (_) {
      throw const AuthServiceException(
        'Unable to sign in right now. Please try again.',
      );
    }

    final user = credential.user;

    if (user == null) {
      await _safeSignOut();

      throw const AuthServiceException(
        'Unable to find the authenticated user.',
      );
    }

    // Website `signIn()`: an account an admin / organization permanently
    // deleted can never sign in again, even though its Firebase Auth login
    // may still exist.
    if (await _isAccountBlocked(user.email ?? cleanEmail)) {
      await _safeSignOut();

      throw const AuthServiceException(
        'This account has been deleted. Please contact the administrator.',
      );
    }

    try {
      final userDocument = await _firestore
          .collection(_usersCollection)
          .doc(user.uid)
          .get();

      Map<String, dynamic>? data;

      if (userDocument.exists) {
        data = userDocument.data();
      } else if (cleanRole == 'student') {
        // Website `signIn()`: a student who is signed in to Firebase Auth
        // but has no profile document (the original sign-up stopped
        // halfway) gets one rebuilt from the Auth account instead of being
        // locked out.
        data = await _createFallbackProfile(user, cleanRole);
      } else {
        await _safeSignOut();

        throw const AuthServiceException(
          'Your account profile was not found.',
        );
      }

      if (data == null) {
        await _safeSignOut();

        throw const AuthServiceException(
          'Your account information could not be loaded.',
        );
      }

      final accountRole = _normalizeRole(
        _readString(data, const ['role']),
      );

      if (accountRole.isEmpty) {
        await _safeSignOut();

        throw const AuthServiceException(
          'No role is assigned to this account.',
        );
      }

      if (accountRole != cleanRole) {
        await _safeSignOut();

        throw AuthServiceException(
          'This email is registered as a '
              '${_formatRole(accountRole)}. '
              'Please use the ${_formatRole(accountRole)} sign in.',
        );
      }

      // Persistent login: remember which portal this account belongs to,
      // so the app can reopen it directly next time. (An account that
      // still has to change its starting password is remembered only after
      // it has, so closing the app can't skip that step.)
      if (_readBool(data, const ['passwordChanged']) != false) {
        await SessionService.remember(user.uid, accountRole);
      }

      final name = _readString(
        data,
        const [
          'name',
          'fullName',
          'displayName',
        ],
        fallback: user.displayName ?? 'User',
      );

      final accountEmail = _readString(
        data,
        const ['email'],
        fallback: user.email ?? cleanEmail,
      );

      if (name.isNotEmpty &&
          name != user.displayName) {
        try {
          await user.updateDisplayName(name);
        } catch (_) {
          // The Firestore profile is still valid even if
          // Firebase Auth display-name syncing fails.
        }
      }

      return AuthUserData(
        uid: user.uid,
        email: accountEmail,
        name: name,
        role: accountRole,
        passwordChanged:
        _readBool(
          data,
          const ['passwordChanged'],
        ) ??
            true,
        rollNumber: _readNullableString(
          data,
          const [
            'rollNumber',
            'rollNo',
            'studentId',
          ],
        ),
        employeeId: _readNullableString(
          data,
          const [
            'employeeId',
            'teacherId',
          ],
        ),
        studentClass: _readNullableString(
          data,
          const [
            'class',
            'grade',
            'studentClass',
          ],
        ),
        board: _readNullableString(
          data,
          const ['board'],
        ),
        subject: _readNullableString(
          data,
          const ['subject'],
        ),
        organizationName: _readNullableString(
          data,
          const [
            'organizationName',
            'schoolName',
            'organization',
          ],
        ),
      );
    } on AuthServiceException {
      rethrow;
    } on FirebaseException {
      await _safeSignOut();
      rethrow;
    } catch (_) {
      await _safeSignOut();

      throw const AuthServiceException(
        'Your account information could not be loaded.',
      );
    }
  }

  Future<AuthUserData> loadCurrentUserData() async {
    final user = currentUser;

    if (user == null) {
      throw const AuthServiceException(
        'No authenticated user was found.',
      );
    }

    final document = await _firestore
        .collection(_usersCollection)
        .doc(user.uid)
        .get();

    if (!document.exists || document.data() == null) {
      throw const AuthServiceException(
        'Your account profile was not found.',
      );
    }

    final data = document.data()!;

    return AuthUserData(
      uid: user.uid,
      email: _readString(
        data,
        const ['email'],
        fallback: user.email ?? '',
      ),
      name: _readString(
        data,
        const [
          'name',
          'fullName',
          'displayName',
        ],
        fallback: user.displayName ?? 'User',
      ),
      role: _normalizeRole(
        _readString(data, const ['role']),
      ),
      passwordChanged:
      _readBool(
        data,
        const ['passwordChanged'],
      ) ??
          true,
      rollNumber: _readNullableString(
        data,
        const [
          'rollNumber',
          'rollNo',
          'studentId',
        ],
      ),
      employeeId: _readNullableString(
        data,
        const [
          'employeeId',
          'teacherId',
        ],
      ),
      studentClass: _readNullableString(
        data,
        const [
          'class',
          'grade',
          'studentClass',
        ],
      ),
      board: _readNullableString(
        data,
        const ['board'],
      ),
      subject: _readNullableString(
        data,
        const ['subject'],
      ),
      organizationName: _readNullableString(
        data,
        const [
          'organizationName',
          'schoolName',
          'organization',
        ],
      ),
    );
  }

  Future<void> updatePassword({
    required String newPassword,
  }) async {
    final user = currentUser;
    final cleanPassword = newPassword.trim();

    if (user == null) {
      throw const AuthServiceException(
        'No authenticated user was found.',
      );
    }

    if (cleanPassword.length < 8) {
      throw const AuthServiceException(
        'Password must be at least 8 characters.',
      );
    }

    await user.updatePassword(cleanPassword);

    try {
      await _firestore
          .collection(_usersCollection)
          .doc(user.uid)
          .set(
        {
          'passwordChanged': true,
          'passwordChangedAt':
          FieldValue.serverTimestamp(),
          'updatedAt':
          FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {
      throw const AuthServiceException(
        'Your password was changed, but the account profile '
            'could not be updated. Please contact support.',
      );
    }
  }

  Future<void> sendPasswordResetEmail({
    required String email,
  }) async {
    final cleanEmail = email.trim();

    if (cleanEmail.isEmpty) {
      throw const AuthServiceException(
        'Please enter your email address.',
      );
    }

    await _firebaseAuth.sendPasswordResetEmail(
      email: cleanEmail,
    );
  }
  Future<AuthUserData> signInWithGoogle({
    required String selectedRole,
  }) async {
    final cleanRole = _normalizeRole(selectedRole);

    try {
      await _ensureGoogleSignInInitialized();

      final GoogleSignInAccount googleUser =
      await _googleSignIn.authenticate();

      final GoogleSignInAuthentication googleAuth =
          googleUser.authentication;

      if (googleAuth.idToken == null) {
        throw const AuthServiceException(
          'Google Sign-In did not return an ID token. Please check the '
              'app\'s Google Sign-In configuration.',
        );
      }

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final userCredential =
      await _firebaseAuth.signInWithCredential(
        credential,
      );

      final user = userCredential.user;

      if (user == null) {
        throw const AuthServiceException(
          'Unable to authenticate with Google.',
        );
      }

      // Website `signInWithGoogle()`: same deleted-account check.
      if (await _isAccountBlocked(user.email ?? googleUser.email)) {
        await _safeSignOut();

        throw const AuthServiceException(
          'This account has been deleted. Please contact the administrator.',
        );
      }

      final document = await _firestore
          .collection(_usersCollection)
          .doc(user.uid)
          .get();

      if (!document.exists) {
        await _safeSignOut();

        throw const AuthServiceException(
          'This Google account is not registered in VR LabeXplorer.',
        );
      }

      final data = document.data();

      if (data == null) {
        await _safeSignOut();

        throw const AuthServiceException(
          'Unable to load your account.',
        );
      }

      final accountRole = _normalizeRole(
        _readString(data, const ['role']),
      );

      if (accountRole != cleanRole) {
        await _safeSignOut();

        throw AuthServiceException(
          'This Google account belongs to a ${_formatRole(accountRole)} account.',
        );
      }

      await SessionService.remember(user.uid, accountRole);

      return loadCurrentUserData();
    } on FirebaseAuthException {
      rethrow;
    } on AuthServiceException {
      rethrow;
    } catch (_) {
      throw const AuthServiceException(
        'Google Sign-In failed.',
      );
    }
  }
  /// Has this email been permanently deleted by an admin / organization?
  /// (website: `isAccountBlocked` — the `blockedAccounts` collection.)
  Future<bool> _isAccountBlocked(String email) async {
    final normalized = email.trim().toLowerCase();

    if (normalized.isEmpty) return false;

    try {
      final snapshot = await _firestore
          .collection('blockedAccounts')
          .where('email', isEqualTo: normalized)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (_) {
      // Like the website: if the list can't be read, don't block.
      return false;
    }
  }

  /// Website `signIn()` fallback: writes a minimal profile for a signed-in
  /// account that has none, and returns it.
  Future<Map<String, dynamic>> _createFallbackProfile(
      User user,
      String role,
      ) async {
    final name = (user.displayName ?? '').trim().isNotEmpty
        ? user.displayName!.trim()
        : 'User';

    final profile = <String, dynamic>{
      'id': user.uid,
      'name': name,
      'email': (user.email ?? '').toLowerCase(),
      'role': role,
      'photoURL': ?user.photoURL,
      'class': 'Class 9',
      'board': 'Karachi Sindh Board',
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    };

    await _firestore
        .collection(_usersCollection)
        .doc(user.uid)
        .set(profile);

    return profile;
  }

  Future<void> reloadCurrentUser() async {
    final user = currentUser;

    if (user == null) {
      throw const AuthServiceException(
        'No authenticated user was found.',
      );
    }

    await user.reload();
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    await SessionService.forget();
  }

  Future<void> _safeSignOut() async {
    try {
      await _firebaseAuth.signOut();
    } catch (_) {
      // Avoid hiding the original authentication error.
    }
  }

  static String _normalizeRole(String role) {
    return role.trim().toLowerCase();
  }

  static String _formatRole(String role) {
    if (role.isEmpty) {
      return 'account';
    }

    return '${role[0].toUpperCase()}${role.substring(1)}';
  }

  static String _readString(
      Map<String, dynamic> data,
      List<String> keys, {
        String fallback = '',
      }) {
    for (final key in keys) {
      final value =
          data[key]?.toString().trim() ?? '';

      if (value.isNotEmpty) {
        return value;
      }
    }

    return fallback;
  }

  static String? _readNullableString(
      Map<String, dynamic> data,
      List<String> keys,
      ) {
    final value = _readString(data, keys);

    return value.isEmpty ? null : value;
  }

  static bool? _readBool(
      Map<String, dynamic> data,
      List<String> keys,
      ) {
    for (final key in keys) {
      final value = data[key];

      if (value is bool) {
        return value;
      }

      if (value is String) {
        final normalized =
        value.trim().toLowerCase();

        if (normalized == 'true') {
          return true;
        }

        if (normalized == 'false') {
          return false;
        }
      }

      if (value is num) {
        return value != 0;
      }
    }

    return null;
  }
}

class AuthUserData {
  const AuthUserData({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    required this.passwordChanged,
    this.rollNumber,
    this.employeeId,
    this.studentClass,
    this.board,
    this.subject,
    this.organizationName,
  });

  final String uid;
  final String email;
  final String name;
  final String role;
  final bool passwordChanged;

  final String? rollNumber;
  final String? employeeId;
  final String? studentClass;
  final String? board;
  final String? subject;
  final String? organizationName;

  bool get isStudent => role == 'student';

  bool get isTeacher => role == 'teacher';

  AuthUserData copyWith({
    String? uid,
    String? email,
    String? name,
    String? role,
    bool? passwordChanged,
    String? rollNumber,
    String? employeeId,
    String? studentClass,
    String? board,
    String? subject,
    String? organizationName,
  }) {
    return AuthUserData(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      passwordChanged:
      passwordChanged ?? this.passwordChanged,
      rollNumber: rollNumber ?? this.rollNumber,
      employeeId: employeeId ?? this.employeeId,
      studentClass:
      studentClass ?? this.studentClass,
      board: board ?? this.board,
      subject: subject ?? this.subject,
      organizationName:
      organizationName ?? this.organizationName,
    );
  }
}

class AuthServiceException implements Exception {
  const AuthServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
