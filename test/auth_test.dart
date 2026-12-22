import 'dart:async';

import 'package:exam/features/auth/domain/auth_repository.dart';
import 'package:exam/features/auth/presentation/auth_cubit.dart';
import 'package:exam/features/auth/presentation/auth_screen.dart';
import 'package:exam/l10n/generated/app_localizations.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class TestAuth extends Fake implements AuthRepository {
  @override
  Account? current;
  @override
  Stream<Account?> get changes => const Stream.empty();
  final gate = Completer<void>();
  int attempts = 0;
  @override
  Future<void> register(String email, String password) async {
    attempts++;
    await gate.future;
    current = (uid: 'test', email: email);
  }

  @override
  Future<void> signOut() async {
    current = null;
  }

  @override
  Future<void> signIn(String email, String password) async {
    throw FirebaseAuthException(code: 'invalid-credential');
  }
}

void main() {
  test(
    'AuthCubit rejects duplicate requests and clears identity on logout',
    () async {
      final repo = TestAuth();
      final cubit = AuthCubit(repo);
      addTearDown(cubit.close);
      final pending = cubit.submit(
        ' test@example.com ',
        'sample',
        register: true,
      );
      expect(cubit.state.busy, isTrue);
      expect(
        await cubit.submit('test@example.com', 'sample', register: true),
        isFalse,
      );
      repo.gate.complete();
      expect(await pending, isTrue);
      expect(repo.attempts, 1);
      expect(cubit.state.account?.email, 'test@example.com');
      await cubit.signOut();
      expect(cubit.state.account, isNull);
      expect(
        await cubit.submit('test@example.com', 'sample', register: false),
        isFalse,
      );
      expect(cubit.state.error, 'invalid-credential');
    },
  );
  testWidgets('Sign-in validates fields and registration checks confirmation', (
    tester,
  ) async {
    final repo = TestAuth();
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AuthCubit(repo),
        child: const MaterialApp(
          locale: Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AuthScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.byType(FilledButton));
    expect(find.text('Введите корректную почту'), findsOneWidget);
    await tap(find.text('Регистрация'));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'test@example.com');
    await tester.enterText(fields.at(1), 'sample');
    await tester.enterText(fields.at(2), 'different');
    await tap(find.byType(FilledButton));
    expect(find.text('Пароли не совпадают'), findsOneWidget);
    expect(repo.attempts, 0);
  });
}
