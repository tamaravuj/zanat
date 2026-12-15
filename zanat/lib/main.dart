import 'package:flutter/foundation.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    // Isto što u uputstvu radi FutureBuilder: čekamo inicijalizaciju Firebase-a.
    await Firebase.initializeApp();
    // Samo za lokalni test plaćanja: Functions pozivi idu na računar (10.0.2.2 = emulator -> PC).
    // Prijava i podaci i dalje koriste online Firebase.
    if (kDebugMode &&
        const bool.fromEnvironment('USE_LOCAL_STRIPE_FUNCTIONS')) {
      FirebaseFunctions.instance.useFunctionsEmulator('10.0.2.2', 5001);
    }
    if (kDebugMode &&
        const bool.fromEnvironment('USE_LOCAL_STRIPE_FUNCTIONS')) {
      FirebaseFunctions.instance.useFunctionsEmulator('10.0.2.2', 5001);
    }
    debugPrint(
      'STRIPE CONFIG: lokalne funkcije='
      '${const bool.fromEnvironment('USE_LOCAL_STRIPE_FUNCTIONS')}, '
      'projekat=${Firebase.app().options.projectId}',
    );
  } catch (e) {
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: SelectableText('Firebase nije podešen:\n$e')),
          ),
        ),
      ),
    );
    return;
  }
  runApp(const ZanatApp());
}
