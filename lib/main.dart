import 'package:flutter/services.dart';

import 'features/catalog/data/catalog_repository.dart';

import 'package:material_ui/material_ui.dart';

import 'app/nova_app.dart';
import 'core/config/firebase_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final snapshot = CatalogRepository.decode(
    await rootBundle.loadString('assets/catalog.json'),
  );
  runApp(
    NovaApp(
      initialize: FirebaseServices.initialize,
      snapshot: snapshot,
      locale: const Locale('ru'),
    ),
  );
}
