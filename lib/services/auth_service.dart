import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  AuthService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  User? get currentUser => _firebaseAuth.currentUser;

  Stream<User?> get authStateChanges {
    return _firebaseAuth.authStateChanges();
  }

  Future<AuthUserData> signIn({
    required String email,
    required String password,
    required String selectedRole,
  }) async {
    final credential =
    await _firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw const AuthServiceException(
        'Unable to find the authenticated user.',
      );
    }

    final userDocument = await _firestore
        .collection('users')
        .doc(user.uid)
        .get();

    if (!userDocument.exists) {
      await _firebaseAuth.signOut();

      throw const AuthServiceException(
        'Your account profile was not found.',
      );
    }

    final data = userDocument.data();

    if (data == null) {
      await _firebaseAuth.signOut();

      throw const AuthServiceException(
        'Your account information could not be loaded.',
      );
    }

    final accountRole =
    data['role']?.toString().trim().toLowerCase();

    if (accountRole == null || accountRole.isEmpty) {
      await _firebaseAuth.signOut();

      throw const AuthServiceException(
        'No role is assigned to this account.',
      );
    }

    if (accountRole != selectedRole) {
      await _firebaseAuth.signOut();

      throw AuthServiceException(
        'This email is registered as a $accountRole. '
            'Please use the $accountRole sign in.',
      );
    }

    return AuthUserData(
      uid: user.uid,
      email: data['email']?.toString() ?? user.email ?? '',
      name: data['name']?.toString() ?? user.displayName ?? 'User',
      role: accountRole,
      passwordChanged: data['passwordChanged'] != false,
      rollNumber: data['rollNumber']?.toString(),
      employeeId: data['employeeId']?.toString(),
      studentClass: data['class']?.toString(),
      board: data['board']?.toString(),
      subject: data['subject']?.toString(),
    );
  }

  Future<void> updatePassword({
    required String newPassword,
  }) async {
    final user = _firebaseAuth.currentUser;

    if (user == null) {
      throw const AuthServiceException(
        'No authenticated user was found.',
      );
    }

    await user.updatePassword(newPassword);

    await _firestore.collection('users').doc(user.uid).update({
      'passwordChanged': true,
    });
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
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
}

class AuthServiceException implements Exception {
  const AuthServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}