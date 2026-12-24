import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../l10n/generated/app_localizations.dart';
import '../di/account_dependencies.dart';
import '../startup/startup_cubit.dart';

abstract final class AppRouter {
  static final routes = <String, WidgetBuilder>{
    Navigator.defaultRouteName: (_) => const _StartupGate(),
  };
}

class _StartupGate extends StatelessWidget {
  const _StartupGate();

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return BlocBuilder<StartupCubit, StartupState>(
      builder: (context, state) => switch (state) {
        Starting() => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        Ready() => const AccountDependencies(child: HomeScreen()),
        StartupFailed(:final failure) => Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      failure == AppFailure.network
                          ? strings.networkError
                          : strings.startFailed,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: context.read<StartupCubit>().start,
                      child: Text(strings.retry),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      },
    );
  }
}
