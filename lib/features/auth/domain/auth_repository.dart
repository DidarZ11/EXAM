typedef Account = ({String uid, String email});

abstract interface class AuthRepository {
  Account? get current;
  Stream<Account?> get changes;
  Future<void> signIn(String email, String password);
  Future<void> register(String email, String password);
  Future<void> signOut();
}
