import 'dart:io';

import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';

/// Phone push stays off while this is null. The in-app list still works.
///
/// `flutterfire configure` writes [DefaultFirebaseOptions]. Android still
/// needs `google-services.json`, and the API needs `FIREBASE_CREDENTIALS`.
/// For iOS, turn on Push Notifications and set the code signing
/// entitlements to `Runner/Runner.entitlements` for debug and
/// `Runner/RunnerRelease.entitlements` for release.
FirebaseOptions? get choirdFirebaseOptions {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return null;
  }

  return DefaultFirebaseOptions.currentPlatform;
}
