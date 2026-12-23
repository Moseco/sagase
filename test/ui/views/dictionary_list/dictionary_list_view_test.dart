import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:sagase/ui/views/dictionary_list/dictionary_list_view.dart';
import 'package:sagase/ui/views/dictionary_list/dictionary_list_viewmodel.dart';
import 'package:sagase/ui/widgets/grammar_list_item.dart';
import 'package:sagase/ui/widgets/kanji_list_item.dart';
import 'package:sagase/ui/widgets/vocab_list_item.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';

import '../../../helpers/common/grammar_data.dart';
import '../../../helpers/common/kanji_data.dart';
import '../../../helpers/common/vocab_data.dart';
import '../../../helpers/mocks.dart';

void main() {
  group('DictionaryListViewTest', () {
    setUp(() => registerServices());
    tearDown(() => unregisterServices());

    testWidgets('Empty predefined dictionary list', (tester) async {
      getAndRegisterDictionaryService(
        getVocabList: [],
        getKanjiList: [],
        getGrammarList: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DictionaryListView(
            PredefinedDictionaryList(
              id: 0,
              name: 'Name',
              vocab: [],
              kanji: [],
              grammar: [],
            ),
          ),
        ),
      );

      expect(find.text('Name'), findsOne);
      expect(find.byType(PopupMenuButton<PopupMenuItemType>), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOne);

      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(TabBar), findsNothing);
    });

    testWidgets('Empty my dictionary list', (tester) async {
      getAndRegisterDictionaryService(
        getVocabList: [],
        getKanjiList: [],
        getGrammarList: [],
        watchMyDictionaryListItems: [
          DictionaryItemIdsResult(
            vocabIds: [],
            kanjiIds: [],
            grammarIds: [],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DictionaryListView(
            MyDictionaryList(
              id: 0,
              name: 'Name',
              timestamp: DateTime.now(),
            ),
          ),
        ),
      );

      expect(find.text('Name'), findsOneWidget);
      expect(find.byType(PopupMenuButton<PopupMenuItemType>), findsOne);
      expect(find.byType(CircularProgressIndicator), findsOne);

      await tester.pumpAndSettle();

      expect(find.textContaining('This list is currently empty'), findsOne);
      expect(find.byType(TabBar), findsNothing);
    });

    testWidgets('My dictionary list with vocab', (tester) async {
      getAndRegisterDictionaryService(
        getVocabList: [getVocab1(), getVocab2()],
        getKanjiList: [],
        getGrammarList: [],
        watchMyDictionaryListItems: [
          DictionaryItemIdsResult(
            vocabIds: [0, 1],
            kanjiIds: [],
            grammarIds: [],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DictionaryListView(
            MyDictionaryList(
              id: 0,
              name: 'Name',
              timestamp: DateTime.now(),
              vocab: [0, 1],
            ),
          ),
        ),
      );

      expect(find.byType(VocabListItem), findsNothing);

      await tester.pumpAndSettle();

      expect(find.byType(VocabListItem), findsExactly(2));
      expect(find.byType(TabBar), findsNothing);
    });

    testWidgets('My dictionary list with kanji', (tester) async {
      getAndRegisterDictionaryService(
        getVocabList: [],
        getKanjiList: [getKanji1()],
        getGrammarList: [],
        watchMyDictionaryListItems: [
          DictionaryItemIdsResult(
            vocabIds: [],
            kanjiIds: [2],
            grammarIds: [],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DictionaryListView(
            MyDictionaryList(
              id: 0,
              name: 'Name',
              timestamp: DateTime.now(),
              kanji: [2],
            ),
          ),
        ),
      );

      expect(find.byType(KanjiListItem), findsNothing);

      await tester.pumpAndSettle();

      expect(find.byType(KanjiListItem), findsOne);
      expect(find.byType(TabBar), findsNothing);
    });

    testWidgets('My dictionary list with grammar', (tester) async {
      getAndRegisterDictionaryService(
        getVocabList: [],
        getKanjiList: [],
        getGrammarList: [getGrammar1()],
        watchMyDictionaryListItems: [
          DictionaryItemIdsResult(
            vocabIds: [],
            kanjiIds: [],
            grammarIds: [3],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DictionaryListView(
            MyDictionaryList(
              id: 0,
              name: 'Name',
              timestamp: DateTime.now(),
              grammar: [3],
            ),
          ),
        ),
      );

      expect(find.byType(GrammarListItem), findsNothing);

      await tester.pumpAndSettle();

      expect(find.byType(GrammarListItem), findsOne);
      expect(find.byType(TabBar), findsNothing);
    });

    testWidgets('My dictionary list with vocab and kanji', (tester) async {
      getAndRegisterDictionaryService(
        getVocabList: [getVocab1(), getVocab2()],
        getKanjiList: [getKanji1()],
        getGrammarList: [],
        watchMyDictionaryListItems: [
          DictionaryItemIdsResult(
            vocabIds: [0, 1],
            kanjiIds: [2],
            grammarIds: [],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(splashFactory: NoSplash.splashFactory),
          home: DictionaryListView(
            MyDictionaryList(
              id: 0,
              name: 'Name',
              timestamp: DateTime.now(),
              vocab: [0, 1],
              kanji: [2],
            ),
          ),
        ),
      );

      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(VocabListItem), findsNothing);
      expect(find.byType(KanjiListItem), findsNothing);

      await tester.pumpAndSettle();

      expect(find.byType(TabBar), findsOne);
      expect(find.byType(VocabListItem), findsExactly(2));
      expect(find.byType(KanjiListItem), findsNothing);

      await tester.tap(find.textContaining('Kanji'));
      await tester.pumpAndSettle();

      expect(find.byType(VocabListItem), findsNothing);
      expect(find.byType(KanjiListItem), findsOne);
    });

    testWidgets('My dictionary list with vocab, kanji, and grammar',
        (tester) async {
      getAndRegisterDictionaryService(
        getVocabList: [getVocab1(), getVocab2()],
        getKanjiList: [getKanji1()],
        getGrammarList: [getGrammar1()],
        watchMyDictionaryListItems: [
          DictionaryItemIdsResult(
            vocabIds: [0, 1],
            kanjiIds: [2],
            grammarIds: [3],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(splashFactory: NoSplash.splashFactory),
          home: DictionaryListView(
            MyDictionaryList(
              id: 0,
              name: 'Name',
              timestamp: DateTime.now(),
              vocab: [0, 1],
              kanji: [2],
              grammar: [3],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(TabBar), findsOne);
      expect(find.byType(VocabListItem), findsExactly(2));
      expect(find.byType(KanjiListItem), findsNothing);
      expect(find.byType(GrammarListItem), findsNothing);

      await tester.tap(find.textContaining('Kanji'));
      await tester.pumpAndSettle();

      expect(find.byType(VocabListItem), findsNothing);
      expect(find.byType(KanjiListItem), findsOne);
      expect(find.byType(GrammarListItem), findsNothing);

      await tester.tap(find.textContaining('Grammar'));
      await tester.pumpAndSettle();

      expect(find.byType(VocabListItem), findsNothing);
      expect(find.byType(KanjiListItem), findsNothing);
      expect(find.byType(GrammarListItem), findsOne);
    });

    testWidgets('Search within list', (tester) async {
      getAndRegisterDictionaryService(
        getVocabList: [getVocab1(), getVocab2()],
        getKanjiList: [getKanji1()],
        getGrammarList: [getGrammar1()],
        watchMyDictionaryListItems: [
          DictionaryItemIdsResult(
            vocabIds: [0, 1],
            kanjiIds: [2],
            grammarIds: [3],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(splashFactory: NoSplash.splashFactory),
          home: DictionaryListView(
            MyDictionaryList(
              id: 0,
              name: 'Name',
              timestamp: DateTime.now(),
              vocab: [0, 1],
              kanji: [2],
              grammar: [3],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Search list'));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOne);
      expect(find.text('Name'), findsNothing);
      expect(find.byTooltip('Study flashcards'), findsNothing);

      // Romaji reading only matches vocab
      await tester.enterText(find.byType(TextField), 'ichi');
      await tester.pumpAndSettle();

      expect(find.text('Vocab (1)'), findsOne);
      expect(find.text('Kanji (0)'), findsOne);
      expect(find.text('Grammar (0)'), findsOne);
      expect(find.byType(VocabListItem), findsOne);

      await tester.tap(find.text('Kanji (0)'));
      await tester.pumpAndSettle();
      expect(find.text('No matches in this list'), findsOne);

      // English matches vocab definition and kanji meaning
      await tester.enterText(find.byType(TextField), 'one');
      await tester.pumpAndSettle();

      expect(find.text('Vocab (1)'), findsOne);
      expect(find.text('Kanji (1)'), findsOne);
      expect(find.byType(KanjiListItem), findsOne);

      // Curly quotes typed by iOS are replaced with straight quotes
      for (final (typed, expected) in [
        ('‘one’', "'one'"),
        ('“one”', '"one"'),
      ]) {
        await tester.enterText(find.byType(TextField), typed);
        await tester.pumpAndSettle();

        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          expected,
        );
        expect(find.text('Vocab (1)'), findsOne);
        expect(find.text('Kanji (1)'), findsOne);
      }

      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      expect(find.text('Vocab'), findsOne);
      expect(find.text('Kanji'), findsOne);

      await tester.enterText(find.byType(TextField), 'want');
      await tester.pumpAndSettle();
      expect(find.text('Grammar (1)'), findsOne);

      final dynamic widgetsAppState = tester.state(find.byType(WidgetsApp));
      await widgetsAppState.didPopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNothing);
      expect(find.text('Name'), findsOne);
      expect(find.text('Grammar'), findsOne);
      expect(find.byType(DictionaryListView), findsOne);

      await tester.tap(find.byTooltip('Search list'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOne);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Vocab (0)'), findsOne);
      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();
      expect(find.text('Vocab'), findsOne);
    });

    group('Search scroll position', () {
      const itemCount = 100;
      late StreamController<DictionaryItemIdsResult> itemIds;

      setUp(() => itemIds = StreamController<DictionaryItemIdsResult>());
      tearDown(() => itemIds.close());

      void addItemIds(List<int> ids) => itemIds.add(
            DictionaryItemIdsResult(
              vocabIds: ids,
              kanjiIds: ids,
              grammarIds: ids,
            ),
          );

      double scrollOffset(WidgetTester tester) => tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            ),
          )
          .position
          .pixels;

      Future<void> scrollDown(WidgetTester tester) async {
        await tester.drag(find.byType(ListView), const Offset(0, -1000));
        await tester.pumpAndSettle();
        expect(scrollOffset(tester), greaterThan(0));
      }

      // Every item matches the search 'match'
      Future<void> pumpLongList(WidgetTester tester) async {
        final service = getAndRegisterDictionaryService();
        when(service.watchMyDictionaryListItems(any))
            .thenAnswer((_) => itemIds.stream);
        when(service.getVocabList(any)).thenAnswer(
          (invocation) async => [
            for (final id in invocation.positionalArguments.first as List<int>)
              Vocab(id: id, pos: null, common: true, frequencyScore: 0)
                ..readings = [
                  VocabReading(
                    id: id,
                    vocabId: id,
                    reading: 'いち',
                    readingRomaji: 'ichi',
                    primaryPair: true,
                  ),
                ]
                ..definitions = [
                  VocabDefinition(
                    id: id,
                    vocabId: id,
                    definition: 'match $id',
                    waseieigo: false,
                  ),
                ],
          ],
        );
        when(service.getKanjiList(any)).thenAnswer(
          (invocation) async => [
            for (final id in invocation.positionalArguments.first as List<int>)
              Kanji(
                id: id,
                kanji: '一',
                meaning: 'match $id',
                radical: '一',
                components: null,
                grade: null,
                strokeCount: 1,
                frequency: null,
                jlpt: null,
                strokes: null,
                compounds: null,
              ),
          ],
        );
        when(service.getGrammarList(any)).thenAnswer(
          (invocation) async => [
            for (final id in invocation.positionalArguments.first as List<int>)
              Grammar(
                id: id,
                form: '〜たい',
                meaning: 'match $id',
                jlptLevel: 5,
                exampleJapanese: '',
                exampleEnglish: '',
              ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(splashFactory: NoSplash.splashFactory),
            home: DictionaryListView(
              MyDictionaryList(
                id: 0,
                name: 'Name',
                timestamp: DateTime.now(),
                vocab: [],
                kanji: [],
                grammar: [],
              ),
            ),
          ),
        );
        addItemIds(List.generate(itemCount, (i) => i));
        await tester.pumpAndSettle();
      }

      for (final tab in ['Vocab', 'Kanji', 'Grammar']) {
        testWidgets('$tab starts at the top when search changes',
            (tester) async {
          await pumpLongList(tester);
          await tester.tap(find.text(tab));
          await tester.pumpAndSettle();
          await scrollDown(tester);

          final offset = scrollOffset(tester);
          await tester.tap(find.byTooltip('Search list'));
          await tester.pumpAndSettle();
          expect(scrollOffset(tester), offset);

          await tester.enterText(find.byType(TextField), 'mat');
          await tester.pumpAndSettle();
          expect(find.text('$tab ($itemCount)'), findsOne);
          expect(scrollOffset(tester), 0);

          await scrollDown(tester);
          await tester.enterText(find.byType(TextField), 'match');
          await tester.pumpAndSettle();
          expect(scrollOffset(tester), 0);
        });
      }

      testWidgets('kept when list items change during search', (tester) async {
        await pumpLongList(tester);
        await tester.tap(find.byTooltip('Search list'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'match');
        await tester.pumpAndSettle();
        await scrollDown(tester);
        final offset = scrollOffset(tester);

        addItemIds(List.generate(itemCount - 1, (i) => i));
        await tester.pumpAndSettle();
        expect(find.text('Vocab (${itemCount - 1})'), findsOne);
        expect(scrollOffset(tester), offset);
      });
    });

    testWidgets('Search with conjugated word', (tester) async {
      final vocab = getVocab1();
      getAndRegisterDictionaryService(
        getVocabList: [vocab, getVocab2()],
        getKanjiList: [],
        getGrammarList: [],
      );
      JapaneseTextToken token(String base) => JapaneseTextToken(
            original: base,
            base: base,
            baseReading: base,
            rubyTextPairs: [RubyTextPair(writing: base)],
          );
      final base = vocab.writings!.first.writing;
      final mecabService = getAndRegisterMecabService(
        parseTextList: [
          [token(base)],
          [token('無い')],
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DictionaryListView(
            PredefinedDictionaryList(
              id: 0,
              name: 'Name',
              vocab: [0, 1],
              kanji: [],
              grammar: [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Search list'));
      await tester.pumpAndSettle();

      for (final (text, matcher) in [(base, findsOne), ('zzz', findsNothing)]) {
        await tester.enterText(find.byType(TextField), text);
        await tester.pumpAndSettle();
        expect(find.byType(VocabListItem), matcher);
      }
      verifyNever(mecabService.parseText(any));

      await tester.enterText(find.byType(TextField), '$baseった');
      await tester.pumpAndSettle();
      expect(find.byType(VocabListItem), findsOne);
      verify(mecabService.parseText('$baseった')).called(1);

      await tester.enterText(find.byType(TextField), '無かった');
      await tester.pumpAndSettle();
      expect(find.byType(VocabListItem), findsNothing);
      expect(find.text('No matches in this list'), findsOne);
    });

    testWidgets('Search hidden for empty list', (tester) async {
      getAndRegisterDictionaryService(
        getVocabList: [],
        getKanjiList: [],
        getGrammarList: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DictionaryListView(
            PredefinedDictionaryList(
              id: 0,
              name: 'Name',
              vocab: [],
              kanji: [],
              grammar: [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Search list'), findsNothing);
    });
  });
}
