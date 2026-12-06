import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app_shell.dart';
import 'app/constants.dart';
import 'app/theme.dart';
import 'core/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseReady = await _initFirebase();

  runApp(
    // ProviderScope stores the state of all Riverpod providers.
    ProviderScope(
      overrides: [firebaseReadyProvider.overrideWithValue(firebaseReady)],
      child: const MyApp(),
    ),
  );
}

// Firebase needs the config made by `flutterfire configure` (see README).
// Without it the app still runs, but ratings, comments and likes are only
// kept in memory until the app closes.
Future<bool> _initFirebase() async {
  try {
    await Firebase.initializeApp();
  } catch (error) {
    debugPrint('Firebase is not set up, using in-memory data: $error');
    return false;
  }

  if (useTemporaryAccount && FirebaseAuth.instance.currentUser == null) {
    try {
      await FirebaseAuth.instance.signInAnonymously();
    } catch (error) {
      // Anonymous sign-in must be enabled in the Firebase console.
      debugPrint('Temporary sign-in failed: $error');
    }
  }
  return true;
}

// The root widget: sets the app-wide theme and the first screen.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      theme: AppTheme.dark,
      home: const AppShell(),
    );
  }
}
