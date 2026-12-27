import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart'
    show FlutterError, PlatformDispatcher, kDebugMode;
import 'package:sagase/app/app.locator.dart';
import 'package:sagase/firebase_options.dart';
import 'package:sagase/services/shared_preferences_service.dart';
import 'package:stacked/stacked_annotations.dart';

class FirebaseService implements InitializableDependency {
  final _sharedPreferencesService = locator<SharedPreferencesService>();

  bool get analyticsEnabled => _sharedPreferencesService.getAnalyticsEnabled();
  bool get crashlyticsEnabled =>
      FirebaseCrashlytics.instance.isCrashlyticsCollectionEnabled;

  @override
  Future<void> init() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Pass all uncaught "fatal" errors from the framework to Crashlytics
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    // Pass all uncaught asynchronous errors that aren't handled by the Flutter framework to Crashlytics
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }

  Future<void> setAnalyticsEnabled(bool enabled) async {
    await FirebaseAnalytics.instance
        .setAnalyticsCollectionEnabled(!kDebugMode && enabled);
    await _sharedPreferencesService.setAnalyticsEnabled(enabled);
  }

  Future<void> setCrashlyticsEnabled(bool enabled) async {
    await FirebaseCrashlytics.instance
        .setCrashlyticsCollectionEnabled(!kDebugMode && enabled);
  }

  Future<void> setCollectionChoices({
    required bool analytics,
    required bool crashlytics,
  }) async {
    await setAnalyticsEnabled(analytics);
    await setCrashlyticsEnabled(crashlytics);
  }

  Future<String?> getAppInstanceId() async {
    return FirebaseAnalytics.instance.appInstanceId;
  }
}
