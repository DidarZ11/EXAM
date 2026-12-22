import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app/nova_app.dart';
import 'firebase_options.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NovaApp(initialize: initializeFirebase, locale: Locale('ru')));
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
