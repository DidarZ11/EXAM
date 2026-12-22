import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'theme/nova_theme.dart';

import '../core/config/app_config.dart';
import '../l10n/generated/app_localizations.dart';
import 'di/app_dependencies.dart';
import 'router/app_router.dart';

class NovaApp extends StatelessWidget {
  const NovaApp({required this.initialize, this.locale, super.key});
  final Locale? locale;
  final Future<void> Function() initialize;

  @override
  Widget build(BuildContext context) => AppDependencies(
    initialize: initialize,
    child: BlocProvider(
      create: (_) => ThemeCubit(),
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, mode) => MaterialApp(
          locale: locale,
          theme: NovaTheme.build(Brightness.light),
          darkTheme: NovaTheme.build(Brightness.dark),
          themeMode: mode,
          title: AppConfig.name,
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routes: AppRouter.routes,
        ),
      ),
    ),
  );
}
