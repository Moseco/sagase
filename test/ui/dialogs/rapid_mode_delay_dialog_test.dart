import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:sagase/ui/dialogs/rapid_mode_delay_dialog.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../helpers/mocks.dart';

void main() {
  group('RapidModeDelayDialogTest', () {
    setUp(() => registerServices());
    tearDown(() => unregisterServices());

    const options = {
      'No delay': 0,
      '500 ms': 500,
      '750 ms': 750,
      '1 second': 1000,
      '1.5 seconds': 1500,
    };

    Future<MockSharedPreferencesService> pumpDialog(
      WidgetTester tester,
      int current,
    ) async {
      final sharedPreferencesService =
          getAndRegisterSharedPreferencesService(getRapidModeDelay: current);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RapidModeDelayDialog(
              key: UniqueKey(),
              request: DialogRequest(),
              completer: (_) => fail('Dialog should stay open'),
            ),
          ),
        ),
      );
      return sharedPreferencesService;
    }

    Offset stopPosition(WidgetTester tester, int index) {
      // Space between the edge of the slider and its track
      const padding = 24.0;
      final rect = tester.getRect(find.byType(Slider));
      final trackWidth = rect.width - padding * 2;
      return Offset(
        rect.left + padding + trackWidth * index / (options.length - 1),
        rect.center.dy,
      );
    }

    testWidgets('Starts on the saved delay', (tester) async {
      for (final option in options.entries) {
        final sharedPreferencesService = await pumpDialog(tester, option.value);

        expect(find.text(option.key), findsOne);
        verifyNever(sharedPreferencesService.setRapidModeDelay(any));
      }
    });

    testWidgets('Tapping a stop saves its delay', (tester) async {
      final sharedPreferencesService = await pumpDialog(tester, 500);

      for (final (index, title) in options.keys.indexed) {
        await tester.tapAt(stopPosition(tester, index));
        await tester.pumpAndSettle();

        expect(find.text(title), findsOne);
        verify(sharedPreferencesService.setRapidModeDelay(options[title]!))
            .called(1);
      }
    });

    testWidgets('Dragging only saves when released', (tester) async {
      final sharedPreferencesService = await pumpDialog(tester, 0);

      final gesture = await tester.startGesture(stopPosition(tester, 0));
      for (int i = 1; i < options.length; i++) {
        await gesture.moveTo(stopPosition(tester, i));
        await tester.pumpAndSettle();
        expect(find.text(options.keys.elementAt(i)), findsOne);
      }
      verifyNever(sharedPreferencesService.setRapidModeDelay(any));

      await gesture.up();
      await tester.pumpAndSettle();
      expect(
        verify(sharedPreferencesService.setRapidModeDelay(captureAny)).captured,
        [1500],
      );
    });

    testWidgets('Unknown delay starts on the default', (tester) async {
      await pumpDialog(tester, 250);

      expect(find.text('500 ms'), findsOne);
    });
  });
}
