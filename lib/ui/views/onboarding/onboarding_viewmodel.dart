import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:introduction_screen/introduction_screen.dart';
import 'package:sagase/app/app.locator.dart';
import 'package:sagase/services/firebase_service.dart';
import 'package:sagase/services/shared_preferences_service.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';
import 'package:url_launcher/url_launcher.dart';

class OnboardingViewModel extends BaseViewModel {
  final _navigationService = locator<NavigationService>();
  final _sharedPreferencesService = locator<SharedPreferencesService>();
  final _firebaseService = locator<FirebaseService>();
  final _snackbarService = locator<SnackbarService>();

  static const settingsPage = 3;

  final introKey = GlobalKey<IntroductionScreenState>();

  int _currentPage = 0;
  bool _loggingChosen = false;

  bool get showSkip => _currentPage < settingsPage;

  bool get properNounsEnabled =>
      _sharedPreferencesService.getProperNounsEnabled();
  bool get analyticsEnabled => _firebaseService.analyticsEnabled;
  bool get crashlyticsEnabled => _firebaseService.crashlyticsEnabled;

  void setCurrentPage(int page) {
    _currentPage = page;
    rebuildUi();
  }

  /// The settings page can't be left until a logging choice is made.
  bool canProgress(int page) => page != settingsPage || _loggingChosen;

  void skipToSettings() {
    introKey.currentState?.animateScroll(settingsPage);
  }

  void finishOnboarding() {
    _sharedPreferencesService.setOnboardingFinished();
    _navigationService.back();
  }

  void setProperNounsEnabled(bool value) {
    _sharedPreferencesService.setProperNounsEnabled(value);
    rebuildUi();
  }

  Future<void> setLoggingChoice(bool analytics, bool crashlytics) async {
    await updateLoggingChoice(analytics, crashlytics);
    introKey.currentState?.next();
  }

  Future<void> updateLoggingChoice(bool analytics, bool crashlytics) async {
    _loggingChosen = true;
    rebuildUi();
    await _firebaseService.setCollectionChoices(
      analytics: analytics,
      crashlytics: crashlytics,
    );
    rebuildUi();
  }

  Future<void> openPrivacyPolicy() async {
    try {
      if (!await launchUrl(
        Uri.parse(r'https://hammarlund.dev/sagase/privacy'),
      )) {
        _snackbarService.showSnackbar(message: 'Failed to open privacy policy');
      }
    } catch (_) {
      _snackbarService.showSnackbar(message: 'Failed to open privacy policy');
    }
  }
}
