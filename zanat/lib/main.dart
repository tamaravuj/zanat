import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    // Isto što u uputstvu radi FutureBuilder: čekamo inicijalizaciju Firebase-a.
    await Firebase.initializeApp();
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
