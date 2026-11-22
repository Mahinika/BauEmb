import 'package:firebase_auth/firebase_auth.dart';

import '../../strings_sv.dart';

class AppUser {
  const AppUser({required this.uid, required this.email});

  final String uid;
  final String? email;
}

class AuthFailure implements Exception {
  AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class AuthRepository {
  Stream<AppUser?> watchUser();

  Future<void> signIn({required String email, required String password});

  Future<void> signUp({required String email, required String password});

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuth get _auth => FirebaseAuth.instance;

  AppUser? _map(User? user) {
    if (user == null) return null;
    return AppUser(uid: user.uid, email: user.email);
  }

  @override
  Stream<AppUser?> watchUser() {
    return _auth.authStateChanges().map(_map);
  }

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_signInMessage(e.code));
    }
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      try {
        await credential.user?.sendEmailVerification();
      } on FirebaseAuthException {
        // The account exists even if the verification mail could not be sent.
      }
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_signUpMessage(e.code));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-email') {
        throw AuthFailure(StringsSv.authInvalidEmail);
      }
      if (e.code == 'too-many-requests') {
        throw AuthFailure(StringsSv.authTooManyRequests);
      }
      if (e.code == 'network-request-failed') {
        throw AuthFailure(StringsSv.authNetwork);
      }
      if (e.code == 'operation-not-allowed') {
        throw AuthFailure(StringsSv.authEmailSignInDisabled);
      }
      // Unknown address and bad format both return normally, so accounts
      // cannot be probed and the user still gets the neutral confirmation.
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _signInMessage(String code) {
    return switch (code) {
      'invalid-email' => StringsSv.authInvalidEmail,
      'user-disabled' => StringsSv.authUserDisabled,
      'too-many-requests' => StringsSv.authTooManyRequests,
      'network-request-failed' => StringsSv.authNetwork,
      'operation-not-allowed' => StringsSv.authEmailSignInDisabled,
      _ => StringsSv.authWrongCredentials,
    };
  }

  String _signUpMessage(String code) {
    return switch (code) {
      'invalid-email' => StringsSv.authInvalidEmail,
      'email-already-in-use' => StringsSv.authEmailInUse,
      'weak-password' => StringsSv.authWeakPassword,
      'too-many-requests' => StringsSv.authTooManyRequests,
      'network-request-failed' => StringsSv.authNetwork,
      'operation-not-allowed' => StringsSv.authEmailSignInDisabled,
      _ => StringsSv.authSignUpFailed,
    };
  }
}
