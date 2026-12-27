import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:introduction_screen/introduction_screen.dart';
import 'package:mockito/mockito.dart';
import 'package:sagase/app/app.locator.dart';
import 'package:sagase/services/firebase_service.dart';
import 'package:sagase/ui/views/onboarding/onboarding_view.dart';
import 'package:sagase/ui/views/onboarding/onboarding_viewmodel.dart';

import '../../../helpers/mocks.dart';

class _FakeFirebaseService extends Fake implements FirebaseService {
  final bool fail;
  (bool, bool)? choices;

  _FakeFirebaseService({this.fail = false});

  @override
  bool get analyticsEnabled => choices?.$1 ?? false;
  @override
  bool get crashlyticsEnabled => choices?.$2 ?? false;

  @override
  Future<void> setCollectionChoices({
    required bool analytics,
    required bool crashlytics,
  }) async {
    if (fail) throw Exception('Failed');
    choices = (analytics, crashlytics);
  }
}

void main() {
  group('OnboardingViewTest', () {
    const settingsPage = OnboardingViewModel.settingsPage;

    late _FakeFirebaseService firebaseService;
    late MockNavigationService navigationService;
    late MockSharedPreferencesService sharedPreferencesService;

    setUp(() {
      navigationService = getAndRegisterNavigationService();
      sharedPreferencesService = getAndRegisterSharedPreferencesService();
      when(sharedPreferencesService.setOnboardingFinished())
          .thenAnswer((_) async {});
      getAndRegisterSnackbarService();
    });
    tearDown(() => locator.reset());

    int currentPage(WidgetTester tester) => tester
        .state<IntroductionScreenState>(find.byType(IntroductionScreen))
        .getCurrentPage();

    Future<void> pumpView(WidgetTester tester, {bool fail = false}) async {
      // Small phone, the choice must be reachable since it can't be skipped
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      firebaseService = _FakeFirebaseService(fail: fail);
      locator.registerSingleton<FirebaseService>(firebaseService);
      await tester.pumpWidget(const MaterialApp(home: OnboardingView()));
      await tester.pumpAndSettle();
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    Future<void> swipeForward(WidgetTester tester) async {
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 2000);
      await tester.pumpAndSettle();
    }

    testWidgets('Skip stops at the settings page', (tester) async {
      await pumpView(tester);

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(currentPage(tester), settingsPage);
      expect(find.text('Skip'), findsNothing);
      expect(find.text('Next'), findsNothing);
      verifyNever(sharedPreferencesService.setOnboardingFinished());
    });

    testWidgets('Swiping can not pass the settings page', (tester) async {
      await pumpView(tester);

      for (int i = 0; i < settingsPage + 2; i++) {
        await swipeForward(tester);
      }

      expect(currentPage(tester), settingsPage);
      expect(firebaseService.choices, null);
    });

    testWidgets('Dots can not jump past the settings page', (tester) async {
      await pumpView(tester);

      final dots = tester.getRect(find.bySemanticsLabel('Page 1 of 5'));
      for (double x = dots.left + 2; x < dots.right; x += 4) {
        await tester.tapAt(Offset(x, dots.center.dy));
        await tester.pumpAndSettle();
      }

      expect(currentPage(tester), 0);
    });

    for (final (button, choices) in [
      ('Share', (true, true)),
      ("Don't share", (false, false)),
    ]) {
      testWidgets('$button continues to the last page', (tester) async {
        await pumpView(tester);
        await tapText(tester, 'Skip');

        await tapText(tester, button);

        expect(firebaseService.choices, choices);
        expect(currentPage(tester), settingsPage + 1);

        await tapText(tester, 'Done');
        verify(sharedPreferencesService.setOnboardingFinished()).called(1);
        verify(navigationService.back()).called(1);
      });
    }

    testWidgets('Choose what to share requires a choice', (tester) async {
      await pumpView(tester);
      await tapText(tester, 'Skip');

      await tapText(tester, 'Choose what to share');
      expect(find.text('Next'), findsNothing);

      await tapText(tester, 'Save choices');
      expect(firebaseService.choices, (false, false));
      expect(currentPage(tester), settingsPage + 1);
    });

    testWidgets('Failing to save does not block onboarding', (tester) async {
      await pumpView(tester, fail: true);
      await tapText(tester, 'Skip');

      Object? error;
      await runZonedGuarded(
        () => tapText(tester, 'Share'),
        (e, _) => error = e,
      );
      expect(error, isException);
      expect(currentPage(tester), settingsPage);

      await tapText(tester, 'Next');
      expect(currentPage(tester), settingsPage + 1);
    });
  });
}
