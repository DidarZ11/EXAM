import '../core/config/firebase_services.dart';

import '../features/auth/data/firebase_auth_repository.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/presentation/auth_cubit.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';

import '../features/catalog/data/catalog_api.dart';
import '../features/catalog/data/catalog_repository.dart';
import '../features/catalog/domain/product.dart';
import '../features/catalog/presentation/catalog_cubit.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'theme/nova_theme.dart';

import '../core/config/app_config.dart';
import '../l10n/generated/app_localizations.dart';
import 'di/app_dependencies.dart';
import 'router/app_router.dart';

class NovaApp extends StatelessWidget {
  const NovaApp({
    required this.initialize,
    required this.snapshot,
    this.locale,
    this.auth,
    super.key,
  });
  final Locale? locale;
  final AuthRepository? auth;
  final List<Product> snapshot;
  final Future<void> Function() initialize;

  @override
  Widget build(BuildContext context) => AppDependencies(
    initialize: initialize,
    child: MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              AuthCubit(auth ?? FirebaseAuthRepository(FirebaseServices.auth)),
        ),
        BlocProvider(
          create: (context) =>
              SettingsCubit(context.read<SharedPreferencesAsync>(), locale)
                ..restore(),
        ),
        BlocProvider(
          create: (context) => CatalogCubit(
            CatalogRepository(CatalogApi(context.read<Dio>()), snapshot),
          )..refresh(),
        ),
      ],
      child: BlocBuilder<SettingsCubit, Settings>(
        builder: (context, mode) => MaterialApp(
          locale: mode.locale,
          theme: NovaTheme.build(Brightness.light),
          darkTheme: NovaTheme.build(Brightness.dark),
          themeMode: mode.theme,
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
