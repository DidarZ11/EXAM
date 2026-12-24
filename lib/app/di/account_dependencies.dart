import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/firebase_services.dart';
import '../../features/account/data/account_repository.dart';
import '../../features/auth/presentation/auth_cubit.dart';
import '../../features/catalog/data/review_repository.dart';
import '../../features/catalog/data/user_items_repository.dart';

// Repositories of the current account. Null means guest or disabled sync.
class AccountDependencies extends StatelessWidget {
  const AccountDependencies({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final uid = context.select((AuthCubit c) => c.state.account?.uid);
    final synced = uid != null && FirebaseServices.syncEnabled;
    return MultiRepositoryProvider(
      // A different account gets fresh repositories and a fresh store.
      key: ValueKey(uid),
      providers: [
        RepositoryProvider<UserItemsRepository?>(
          create: (_) =>
              synced ? FirestoreItems(FirebaseServices.db, uid) : null,
        ),
        RepositoryProvider<AccountRepository?>(
          create: (_) =>
              synced ? AccountRepository(FirebaseServices.db, uid) : null,
        ),
        RepositoryProvider<ReviewRepository?>(
          create: (_) =>
              FirebaseServices.syncEnabled && Firebase.apps.isNotEmpty
              ? ReviewRepository(FirebaseServices.db, uid)
              : null,
        ),
      ],
      child: child,
    );
  }
}
