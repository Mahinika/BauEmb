import 'package:firebase_auth/firebase_auth.dart';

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
        throw AuthFailure('Ogiltig e-postadress.');
      }
      if (e.code == 'too-many-requests') {
        throw AuthFailure('För många försök. Vänta en stund och prova igen.');
      }
      if (e.code == 'network-request-failed') {
        throw AuthFailure('Ingen nätverksanslutning.');
      }
      if (e.code == 'operation-not-allowed') {
        throw AuthFailure('E-postinloggning är inte aktiverad.');
      }
      // Same response when the address is unknown, so accounts cannot be probed.
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _signInMessage(String code) {
    return switch (code) {
      'invalid-email' => 'Ogiltig e-postadress.',
      'user-disabled' => 'Kontot är avstängt.',
      'too-many-requests' => 'För många försök. Vänta en stund och prova igen.',
      'network-request-failed' => 'Ingen nätverksanslutning.',
      'operation-not-allowed' => 'E-postinloggning är inte aktiverad.',
      _ => 'Fel e-post eller lösenord.',
    };
  }

  String _signUpMessage(String code) {
    return switch (code) {
      'invalid-email' => 'Ogiltig e-postadress.',
      'email-already-in-use' => 'Det finns redan ett konto med den e-postadressen.',
      'weak-password' => 'Lösenordet är för svagt. Använd minst 8 tecken.',
      'too-many-requests' => 'För många försök. Vänta en stund och prova igen.',
      'network-request-failed' => 'Ingen nätverksanslutning.',
      'operation-not-allowed' => 'E-postinloggning är inte aktiverad.',
      _ => 'Kunde inte skapa kontot.',
    };
  }
}
