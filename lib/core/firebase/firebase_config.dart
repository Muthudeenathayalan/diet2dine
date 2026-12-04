import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:nourish/firebase_options.dart';

class FirebaseConfig {
  static bool isEmulator = false;
  static bool isFirebaseInitialized = false;

  /// Whether Cloud Functions (Blaze tier) are enabled.
  /// Set to false to run 100% serverless on the Free Spark tier via direct Firestore transactions.
  static bool hasCloudFunctions = false;

  /// Target Firestore database name in project dietitian-67654.
  static const String databaseId = 'default';

  /// Primary database instance bound explicitly to the 'default' database.
  static FirebaseFirestore get firestore {
    try {
      if (Firebase.apps.isNotEmpty) {
        return FirebaseFirestore.instanceFor(
          app: Firebase.app(),
          databaseId: databaseId,
        );
      }
    } catch (_) {}
    return FirebaseFirestore.instance;
  }

  static Future<void> initialize({bool forceEmulator = false}) async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      isFirebaseInitialized = true;

      // Enable offline persistence & high-speed client caching on target database
      try {
        firestore.settings = const Settings(
          persistenceEnabled: true,
          cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
        );
      } catch (settingsErr) {
        debugPrint('[FirebaseConfig] Firestore cache settings note: $settingsErr');
      }

      if (forceEmulator) {
        isEmulator = true;
        const host = '127.0.0.1';

        await FirebaseAuth.instance.useAuthEmulator(host, 9099);
        firestore.useFirestoreEmulator(host, 8080);
        await FirebaseStorage.instance.useStorageEmulator(host, 9199);
        FirebaseFunctions.instance.useFunctionsEmulator(host, 5001);

        debugPrint(
          '[FirebaseConfig] Connected to Firebase Local Emulator Suite at $host',
        );
      } else {
        debugPrint(
          '[FirebaseConfig] Connected to live Firebase project: dietitian-67654 (database: $databaseId)',
        );
      }
    } catch (e) {
      debugPrint('[FirebaseConfig] Initialization note: $e');
    }
  }
}
