import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/sync/cloud_sync.dart';
import 'firebase_options.dart';
import 'providers/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
  final firestore = FirebaseFirestore.instanceFor(
    app: Firebase.app(),
    databaseId: firestoreDatabaseId,
  );
  try {
    firestore.settings = const Settings(persistenceEnabled: true);
  } catch (_) {
    // Hot restart tries to apply settings a second time.
  }
  await FirebaseAuth.instance.setLanguageCode('sv');
  runApp(
    ProviderScope(
      overrides: [
        authRequiredProvider.overrideWithValue(true),
      ],
      child: const BauEmbApp(),
    ),
  );
}
