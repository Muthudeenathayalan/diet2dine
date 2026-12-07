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

  /// Whether Firebase Cloud Storage (Blaze tier) is enabled.
  /// Set to false on the Free Spark tier so clients never attempt unsupported binary uploads.
  static bool hasStorage = false;

  static bool get canUseCloudFunctions => hasCloudFunctions || isEmulator;
  static bool get canUseCloudStorage => hasStorage || isEmulator;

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

  static Future<void> initialize({bool? forceEmulator}) async {
    const envEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR');
    const envHost = String.fromEnvironment('EMULATOR_HOST', defaultValue: '127.0.0.1');
    const envAuthPort = int.fromEnvironment('EMULATOR_AUTH_PORT', defaultValue: 9099);
    const envFsPort = int.fromEnvironment('EMULATOR_FIRESTORE_PORT', defaultValue: 8080);
    const envStPort = int.fromEnvironment('EMULATOR_STORAGE_PORT', defaultValue: 9199);
    const envFnPort = int.fromEnvironment('EMULATOR_FUNCTIONS_PORT', defaultValue: 5001);
    final useEmulator = forceEmulator ?? envEmulator;

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      isFirebaseInitialized = true;

      // Enable offline persistence & bounded mobile cache on target database
      try {
        firestore.settings = const Settings(
          persistenceEnabled: true,
          cacheSizeBytes: kIsWeb ? Settings.CACHE_SIZE_UNLIMITED : 100 * 1024 * 1024,
        );
      } catch (settingsErr) {
        debugPrint('[FirebaseConfig] Firestore cache settings note: $settingsErr');
      }

      if (useEmulator) {
        isEmulator = true;

        await FirebaseAuth.instance.useAuthEmulator(envHost, envAuthPort);
        firestore.useFirestoreEmulator(envHost, envFsPort);
        await FirebaseStorage.instance.useStorageEmulator(envHost, envStPort);
        FirebaseFunctions.instance.useFunctionsEmulator(envHost, envFnPort);

        debugPrint(
          '[FirebaseConfig] Connected to Firebase Local Emulator Suite at $envHost',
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
