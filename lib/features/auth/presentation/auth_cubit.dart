import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/auth_repository.dart';

typedef AuthState = ({Account? account, bool busy, String? error});

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this.repo)
    : super((account: repo.current, busy: false, error: null)) {
    subscription = repo.changes.listen((user) {
      if (!isClosed && state.account != user) {
        emit((account: user, busy: state.busy, error: null));
      }
    });
  }
  final AuthRepository repo;
  late final StreamSubscription<Account?> subscription;

  Future<bool> submit(
    String email,
    String password, {
    required bool register,
  }) => _run(
    () => register
        ? repo.register(email.trim(), password)
        : repo.signIn(email.trim(), password),
  );

  Future<bool> signOut() => _run(repo.signOut);
  Future<bool> _run(Future<void> Function() action) async {
    if (state.busy || isClosed) return false;
    emit((account: state.account, busy: true, error: null));
    try {
      await action();
      if (!isClosed) emit((account: repo.current, busy: false, error: null));
      return true;
    } catch (e) {
      if (!isClosed) {
        emit((
          account: repo.current,
          busy: false,
          error: e is FirebaseAuthException ? e.code : 'unknown',
        ));
      }
      return false;
    }
  }

  @override
  Future<void> close() async {
    await subscription.cancel();
    await super.close();
  }
}
