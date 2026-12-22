import 'package:flutter/services.dart';

import 'features/catalog/data/catalog_repository.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app/nova_app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final snapshot = CatalogRepository.decode(
    await rootBundle.loadString('assets/catalog.json'),
  );
  runApp(
    NovaApp(
      initialize: initializeFirebase,
      snapshot: snapshot,
      locale: const Locale('ru'),
    ),
  );
}

Future<void> initializeFirebase() async {
  final app = await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  assert(() {
    debugPrint('NOVA Firebase ready: ${app.options.projectId}');
    return true;
  }());
}
