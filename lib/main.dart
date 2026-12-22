import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  assert(() {
    debugPrint('NOVA Firebase ready: ${app.options.projectId}');
    return true;
  }());
  runApp(const NovaApp());
}

class NovaApp extends StatelessWidget {
  const NovaApp({super.key});

  static const name = 'NOVA';

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: name,
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Color(0xFFF7F7F2),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFFC2F657),
                  borderRadius: BorderRadius.all(Radius.circular(26)),
                ),
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Icon(
                    Icons.shopping_bag_outlined,
                    size: 52,
                    color: Color(0xFF161918),
                  ),
                ),
              ),
              SizedBox(height: 14),
              Text(
                name,
                style: TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -2,
                  color: Color(0xFF161918),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
