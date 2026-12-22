import 'package:material_ui/material_ui.dart';

import '../core/config/app_config.dart';
import '../l10n/generated/app_localizations.dart';
import 'di/app_dependencies.dart';
import 'router/app_router.dart';

class NovaApp extends StatelessWidget {
  const NovaApp({required this.initialize, super.key});
  final Future<void> Function() initialize;

  @override
  Widget build(BuildContext context) => AppDependencies(
    initialize: initialize,
    child: MaterialApp(
      title: AppConfig.name,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routes: AppRouter.routes,
    ),
  );
}
