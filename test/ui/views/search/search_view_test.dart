import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:sagase/app/app.locator.dart';
import 'package:sagase/ui/views/search/search_view.dart';
import 'package:sagase/ui/views/search/search_viewmodel.dart';
import 'package:sagase/ui/views/search/widgets/ocr_widget.dart';
import 'package:sagase/ui/widgets/hand_writing_canvas.dart';
import 'package:sagase/ui/widgets/ocr_image.dart';
import 'package:stacked/stacked.dart';

import '../../../helpers/mocks.dart';

void main() {
  group('SearchViewTest', () {
    late MockDictionaryService dictionaryService;

    setUp(() {
      registerServices();
      getAndRegisterMecabService(parseTextList: [[]]);
      dictionaryService = getAndRegisterDictionaryService();
      when(dictionaryService.getSearchHistory()).thenAnswer((_) async => []);
      when(dictionaryService.setSearchHistoryItem(any))
          .thenAnswer((_) async {});
      when(dictionaryService.searchDictionary(any, any))
          .thenAnswer((_) async => []);
      locator.registerSingleton<SearchViewModel>(SearchViewModel());
    });
    tearDown(() {
      locator.unregister<SearchViewModel>();
      unregisterServices();
    });

    // Search history is saved after a delay, which has to pass before a test ends
    Future<void> waitForHistorySave(WidgetTester tester) =>
        tester.pump(const Duration(milliseconds: 500));

    void setClipboard(WidgetTester tester, String text) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async =>
            call.method == 'Clipboard.getData' ? {'text': text} : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );
    }

    testWidgets('Pasted text is searched the same as typed text',
        (tester) async {
      setClipboard(tester, 'mother’s\nday');
      await tester.pumpWidget(const MaterialApp(home: SearchView()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, "mother's day"), findsOne);

      // Typing the same text does not search again as nothing changed
      await tester.enterText(find.byType(TextField), 'mother’s day');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, "mother's day"), findsOne);
      verify(dictionaryService.searchDictionary("mother's day", any)).called(1);
      await waitForHistorySave(tester);
    });

    testWidgets('Pasted text has the same limit as typed text', (tester) async {
      setClipboard(tester, '猫' * 5000);
      await tester.pumpWidget(const MaterialApp(home: SearchView()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();
      verify(dictionaryService.searchDictionary('猫' * 1000, any)).called(1);
      await waitForHistorySave(tester);
    });

    testWidgets('Text selected in an image is searched the same as typed text',
        (tester) async {
      final searchController = TextEditingController();
      final handWritingController = HandWritingController();
      final keyboardFocusNode = FocusNode();
      addTearDown(searchController.dispose);
      addTearDown(keyboardFocusNode.dispose);

      final viewModel = locator<SearchViewModel>();
      await viewModel.handlePictureTaken(XFile('image.jpg'));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ViewModelBuilder<SearchViewModel>.reactive(
              disposeViewModel: false,
              viewModelBuilder: () => viewModel,
              builder: (context, viewModel, child) => Column(
                children: [
                  OcrWidget(
                    searchController: searchController,
                    handWritingController: handWritingController,
                    keyboardFocusNode: keyboardFocusNode,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      tester
          .widget<OcrImage>(find.byType(OcrImage))
          .onTextSelected!('mother’s\nday');
      expect(searchController.text, "mother's day");
      verify(dictionaryService.searchDictionary("mother's day", any)).called(1);
      await waitForHistorySave(tester);
    });
  });
}
