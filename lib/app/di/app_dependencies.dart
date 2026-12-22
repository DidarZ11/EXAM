import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../startup/startup_cubit.dart';

class AppDependencies extends StatelessWidget {
  const AppDependencies({
    required this.initialize,
    required this.child,
    super.key,
  });
  final Future<void> Function() initialize;
  final Widget child;

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<Dio>(
        create: (_) => createApiClient(),
        dispose: (client) => client.close(force: true),
      ),
      RepositoryProvider<SharedPreferencesAsync>(
        create: (_) => SharedPreferencesAsync(),
      ),
    ],
    child: BlocProvider(
      create: (_) => StartupCubit(initialize)..start(),
      child: child,
    ),
  );
}
