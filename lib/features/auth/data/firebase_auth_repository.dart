import 'package:firebase_auth/firebase_auth.dart';

import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this.auth);
  final FirebaseAuth auth;
  Account? _account(User? u) =>
      u == null ? null : (uid: u.uid, email: u.email ?? '');
  @override
  Account? get current => _account(auth.currentUser);
  @override
  Stream<Account?> get changes => auth.authStateChanges().map(_account);
  @override
  Future<void> register(String email, String password) async {
    await auth.createUserWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> signIn(String email, String password) async {
    await auth.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> signOut() => auth.signOut();
}
