import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/widgets/watch_vault_startup.dart';
import 'firebase_options.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const WatchVaultStartup(initialize: _initialize, ready: WatchVaultApp()),
  );
}

Future<void> _initialize() async {
  var stage = 'firebase';
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    if (!kIsWeb) {
      stage = 'firestore-cache';
      // Remove data cached by Android builds that stored catalog snapshots.
      final firestore = FirebaseFirestore.instance;
      firestore.settings = const Settings(persistenceEnabled: false);
      await firestore.clearPersistence();
    }
  } on Object {
    debugPrint('WatchVault startup failed at $stage.');
    rethrow;
  }
}
