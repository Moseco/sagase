import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:sagase/ui/views/kanji/kanji_view.dart';
import 'package:sagase/ui/widgets/vocab_list_item.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';

import '../../../helpers/common/kanji_data.dart';
import '../../../helpers/mocks.dart';

void main() {
  group('KanjiViewTest', () {
    setUp(() => registerServices());
    tearDown(() => unregisterServices());

    Vocab createVocab(int id, String writing) {
      return Vocab(id: id, pos: null, common: true, frequencyScore: 0)
        ..writings = [
          VocabWriting(
            id: id,
            vocabId: id,
            writing: writing,
            primaryPair: true,
          ),
        ]
        ..readings = [
          VocabReading(
            id: id,
            vocabId: id,
            reading: 'たんてい',
            readingRomaji: 'tantei',
            primaryPair: true,
          ),
        ]
        ..definitions = [
          VocabDefinition(
            id: id,
            vocabId: id,
            definition: 'detective; investigator; sleuth',
            waseieigo: false,
          ),
        ];
    }

    testWidgets('Low information kanji', (tester) async {
      getAndRegisterDictionaryService(
        getMyDictionaryListsContainingDictionaryItem: [],
        getRadical: const Radical(
          id: 0,
          radical: '龜',
          kangxiId: 213,
          strokeCount: 18,
          meaning: 'turtle',
          reading: 'かめ',
          variants: ['亀'],
        ),
        getVocabUsingKanji: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: KanjiView(
            Kanji(
              id: '𪚲'.kanjiCodePoint(),
              kanji: '𪚲',
              meaning: null,
              radical: '龜',
              components: null,
              grade: null,
              strokeCount: 21,
              frequency: null,
              jlpt: null,
              strokes: null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('𪚲'), findsOne);
      expect(find.text('—\nGrade'), findsOne);
      expect(find.text('—\nRank'), findsOne);
      expect(find.text('21\nStrokes'), findsOne);
      expect(find.text('—\nJLPT'), findsOne);

      expect(find.text('Kanji stroke order'), findsNothing);

      expect(find.text('(no meaning)'), findsOne);
      expect(find.textContaining('Kun reading'), findsNothing);
      expect(find.textContaining('On reading'), findsNothing);
      expect(find.textContaining('Nanori'), findsNothing);

      expect(find.text('Radical #213 - turtle'), findsOne);
      expect(find.text('Other components'), findsNothing);

      expect(find.text('Compounds'), findsNothing);
    });

    testWidgets('Basic kanji', (tester) async {
      getAndRegisterDictionaryService(
        getMyDictionaryListsContainingDictionaryItem: [],
        getRadical: const Radical(
          id: 0,
          radical: '手',
          kangxiId: 64,
          strokeCount: 4,
          meaning: 'hand',
          reading: 'て, てへん',
          importance: RadicalImportance.top25,
          variants: ['扌'],
        ),
        getKanjiList: [
          Kanji(
            id: '㓁'.kanjiCodePoint(),
            kanji: '㓁',
            meaning: null,
            radical: '',
            components: null,
            grade: null,
            strokeCount: 3,
            frequency: null,
            jlpt: null,
            strokes: null,
          ),
          Kanji(
            id: '木'.kanjiCodePoint(),
            kanji: '木',
            meaning: null,
            radical: '',
            components: null,
            grade: null,
            strokeCount: 3,
            frequency: null,
            jlpt: null,
            strokes: null,
          ),
        ],
        getVocabUsingKanji: [createVocab(0, '探偵')],
      );

      await tester.pumpWidget(MaterialApp(home: KanjiView(getKanjiBasic())));
      await tester.pumpAndSettle();

      expect(find.text('探'), findsOne);
      expect(find.text('6\nGrade'), findsOne);
      expect(find.text('930\nRank'), findsOne);
      expect(find.text('11\nStrokes'), findsOne);
      expect(find.text('N2\nJLPT'), findsOne);

      expect(find.text('Kanji stroke order'), findsOne);

      expect(find.text('grope; search; look for'), findsOne);
      expect(find.text('さぐる, さがす'), findsOne);
      expect(find.text('タン'), findsOne);
      expect(find.textContaining('Nanori'), findsNothing);

      await tester.scrollUntilVisible(find.text('Compounds'), 100);

      expect(find.text('Radical #64 - hand'), findsOne);
      expect(find.text('Other components'), findsOne);
      expect(find.text('㓁'), findsOne);
      expect(find.text('木'), findsOne);

      expect(find.text('Compounds'), findsOne);
      expect(find.textContaining('探偵'), findsOne);
    });

    testWidgets('7-9 grade kanji', (tester) async {
      getAndRegisterDictionaryService(
        getMyDictionaryListsContainingDictionaryItem: [],
        getRadical: const Radical(
          id: 0,
          radical: '二',
          kangxiId: 7,
          strokeCount: 2,
          meaning: 'two',
          reading: 'ニ',
        ),
        getVocabUsingKanji: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: KanjiView(
            Kanji(
              id: '亜'.kanjiCodePoint(),
              kanji: '亜',
              meaning: null,
              radical: '二',
              components: null,
              grade: KanjiGrade.middleSchool,
              strokeCount: 7,
              frequency: null,
              jlpt: null,
              strokes: null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('亜'), findsOne);
      expect(find.text('7-9\nGrade'), findsOne);
    });

    group('Compounds', () {
      Future<MockDictionaryService> pumpKanjiView(
        WidgetTester tester,
        Future<List<Vocab>> vocabList,
      ) async {
        // Tall enough to build the whole page
        tester.view.physicalSize = const Size(1000, 5000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final dictionaryService = getAndRegisterDictionaryService(
          getMyDictionaryListsContainingDictionaryItem: [],
          getRadical: const Radical(
            id: 0,
            radical: '一',
            kangxiId: 1,
            strokeCount: 1,
            meaning: 'one',
            reading: 'いち',
          ),
        );
        when(dictionaryService.getVocabUsingKanji(any,
                limit: anyNamed('limit')))
            .thenAnswer((_) => vocabList);
        await tester.pumpWidget(MaterialApp(home: KanjiView(getKanji1())));
        return dictionaryService;
      }

      Future<List<Vocab>> createVocabList(int count) async => [
            for (int i = 1; i <= count; i++) createVocab(i, '一$i'),
          ];

      testWidgets('Hidden without vocab', (tester) async {
        await pumpKanjiView(tester, createVocabList(0));
        await tester.pumpAndSettle();

        expect(find.text('Radical #1 - one'), findsOne);
        expect(find.text('Compounds'), findsNothing);
        expect(find.byType(VocabListItem), findsNothing);
        expect(find.text('Show all'), findsNothing);
      });

      testWidgets('Hidden until vocab are loaded', (tester) async {
        final vocabCompleter = Completer<List<Vocab>>();
        await pumpKanjiView(tester, vocabCompleter.future);
        await tester.pump();

        expect(find.text('Radical #1 - one'), findsOne);
        expect(find.text('Compounds'), findsNothing);

        vocabCompleter.complete(createVocabList(1));
        await tester.pumpAndSettle();

        expect(find.text('Compounds'), findsOne);
        expect(find.byType(VocabListItem), findsOne);
      });

      testWidgets('10 vocab are all shown', (tester) async {
        await pumpKanjiView(tester, createVocabList(10));
        await tester.pumpAndSettle();

        expect(find.text('Compounds'), findsOne);
        expect(find.byType(VocabListItem), findsNWidgets(10));
        expect(find.text('Show all'), findsNothing);
      });

      testWidgets('11th vocab is not shown but adds show all', (tester) async {
        final dictionaryService =
            await pumpKanjiView(tester, createVocabList(11));
        await tester.pumpAndSettle();

        verify(dictionaryService.getVocabUsingKanji('一', limit: 11)).called(1);
        expect(find.text('Compounds'), findsOne);
        expect(
          tester
              .widgetList<VocabListItem>(find.byType(VocabListItem))
              .map((e) => e.vocab.id),
          [1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
        );
        expect(find.text('Show all'), findsOne);
      });
    });
  });
}
