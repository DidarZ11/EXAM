import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

abstract final class FirebaseServices {
  static const local = kDebugMode && bool.fromEnvironment('NOVA_EMULATORS');
  // Enable cloud sync only on projects with owner-only NOVA rules deployed.
  static bool get syncEnabled =>
      local ||
      (const bool.hasEnvironment('NOVA_CLOUD_SYNC')
          ? const bool.fromEnvironment('NOVA_CLOUD_SYNC')
          : DefaultFirebaseOptions.android.projectId == 'fluttterexam');
  static FirebaseApp get app =>
      local ? Firebase.app('demo-nova') : Firebase.app();
  static FirebaseAuth get auth => FirebaseAuth.instanceFor(app: app);
  static FirebaseFirestore get db => FirebaseFirestore.instanceFor(app: app);

  static Future<void> initialize() async {
    if (local) {
      await Firebase.initializeApp(
        name: 'demo-nova',
        options: const FirebaseOptions(
          projectId: 'demo-nova',
          apiKey: 'demo-key',
          appId: '1:123456789:android:abcdef123456',
          messagingSenderId: '123456789',
        ),
      );
      await auth.useAuthEmulator('10.0.2.2', 9099);
      db.useFirestoreEmulator('10.0.2.2', 8086);
    } else {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    if (kDebugMode) debugPrint('NOVA Firebase ready: ${app.options.projectId}');
  }
}
