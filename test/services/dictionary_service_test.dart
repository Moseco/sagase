import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_test/flutter_test.dart';
import 'package:sagase/datamodels/isar/my_dictionary_list.dart'
    as isar_my_dictionary_list;
import 'package:sagase/datamodels/user_backup.dart';
import 'package:sagase/services/dictionary_service.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';
import 'package:sagase/utils/date_time_utils.dart';
import 'package:path_provider/path_provider.dart' as path_provider;
import 'package:path/path.dart' as path;
import 'package:sagase/utils/constants.dart' as constants;

import '../helpers/dictionary_service_helper.dart';
import '../helpers/fakes.dart';
import '../helpers/isar_helper.dart';

void main() {
  group('DictionaryServiceTest', () {
    setUp(() => setUpFakePathProvider());
    tearDown(() => cleanUpFakePathProvider());

    group('open', () {
      test('Valid', () async {
        // Create database file with data and close it
        final original = await setUpDictionaryData(inMemory: false);
        await original.close();

        // Open service
        final service = DictionaryService();
        final status = await service.open();
        expect(status, DictionaryStatus.valid);
        await service.close();
      });

      test('Initial install', () async {
        final service = DictionaryService();
        final status = await service.open();
        expect(status, DictionaryStatus.initialInstall);
      });

      test('Migration from Isar to sql required', () async {
        // Create a file with same name as isar database
        File(path.join(
          (await path_provider.getApplicationSupportDirectory()).path,
          constants.isarDatabaseFile,
        )).createSync();

        final service = DictionaryService();
        final status = await service.open();
        expect(status, DictionaryStatus.migrationRequired);
      });

      test('Previous user data transfer was interrupted', () async {
        // Create a file with same name as user data transfer file
        File(path.join(
          (await path_provider.getApplicationSupportDirectory()).path,
          constants.userDataTransferFile,
        )).createSync();

        final service = DictionaryService();
        final status = await service.open();
        expect(status, DictionaryStatus.transferInterrupted);
      });
    });

    group('getVocabByJapaneseTextToken', () {
      test('Kana token with vocab that only has search-only writings',
          () async {
        final database = AppDatabase();
        final service = DictionaryService(database: database);
        await database.batch((batch) {
          batch.insertAll(database.vocabs, [
            // Particle only written with kana
            const VocabsCompanion(
              id: drift.Value(1469800),
              common: drift.Value(true),
              frequencyScore: drift.Value(100210912),
            ),
            // Noun written with kanji
            const VocabsCompanion(
              id: drift.Value(1537250),
              common: drift.Value(true),
              frequencyScore: drift.Value(92899),
            ),
          ]);
          batch.insertAll(database.vocabWritings, [
            const VocabWritingsCompanion(
              vocabId: drift.Value(1469800),
              writing: drift.Value('乃'),
              info: drift.Value([WritingInfo.searchOnlyForm]),
              primaryPair: drift.Value(true),
            ),
            const VocabWritingsCompanion(
              vocabId: drift.Value(1469800),
              writing: drift.Value('之'),
              info: drift.Value([WritingInfo.searchOnlyForm]),
            ),
            const VocabWritingsCompanion(
              vocabId: drift.Value(1537250),
              writing: drift.Value('野'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabReadings, [
            const VocabReadingsCompanion(
              vocabId: drift.Value(1469800),
              reading: drift.Value('の'),
              readingRomaji: drift.Value('no'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(1537250),
              reading: drift.Value('の'),
              readingRomaji: drift.Value('no'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabDefinitions, [
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1469800),
              definition: drift.Value('indicates possessive'),
              waseieigo: drift.Value(false),
            ),
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1537250),
              definition: drift.Value('plain; field'),
              waseieigo: drift.Value(false),
            ),
          ]);
        });

        final results = await service.getVocabByJapaneseTextToken(
          JapaneseTextToken(
            original: 'の',
            base: 'の',
            baseReading: 'ノ',
            rubyTextPairs: [const RubyTextPair(writing: 'の')],
            pos: PartOfSpeech.particle,
          ),
        );

        // Search-only writings do not make the particle a vocab written with kanji
        expect(results.map((e) => e.id), [1469800]);

        await service.close();
      });

      test('Kanji token that is a search-only writing of another vocab',
          () async {
        final database = AppDatabase();
        final service = DictionaryService(database: database);
        await database.batch((batch) {
          batch.insertAll(database.vocabs, [
            const VocabsCompanion(
              id: drift.Value(1445160),
              common: drift.Value(true),
            ),
            const VocabsCompanion(
              id: drift.Value(2252690),
              pos: drift.Value([PartOfSpeech.prefix]),
            ),
          ]);
          batch.insertAll(database.vocabWritings, [
            const VocabWritingsCompanion(
              vocabId: drift.Value(1445160),
              writing: drift.Value('度'),
              primaryPair: drift.Value(true),
            ),
            const VocabWritingsCompanion(
              vocabId: drift.Value(2252690),
              writing: drift.Value('度'),
              info: drift.Value([WritingInfo.searchOnlyForm]),
            ),
          ]);
          batch.insertAll(database.vocabReadings, [
            const VocabReadingsCompanion(
              vocabId: drift.Value(1445160),
              reading: drift.Value('ど'),
              readingRomaji: drift.Value('do'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(2252690),
              reading: drift.Value('ど'),
              readingRomaji: drift.Value('do'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabDefinitions, [
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1445160),
              definition: drift.Value('degree'),
              waseieigo: drift.Value(false),
            ),
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(2252690),
              definition: drift.Value('extreme; ultra'),
              waseieigo: drift.Value(false),
            ),
          ]);
        });

        final results = await service.getVocabByJapaneseTextToken(
          JapaneseTextToken(
            original: '度',
            base: '度',
            baseReading: 'ド',
            rubyTextPairs: [const RubyTextPair(writing: '度', reading: 'ど')],
          ),
        );

        expect(results.map((e) => e.id), [1445160]);

        await service.close();
      });

      test('Kana token that is a search-only reading of another vocab',
          () async {
        final database = AppDatabase();
        final service = DictionaryService(database: database);
        await database.batch((batch) {
          batch.insertAll(database.vocabs, [
            const VocabsCompanion(
              id: drift.Value(1073710),
              common: drift.Value(true),
            ),
            const VocabsCompanion(id: drift.Value(2003200)),
          ]);
          batch.insertAll(database.vocabReadings, [
            const VocabReadingsCompanion(
              vocabId: drift.Value(1073710),
              reading: drift.Value('スモッグ'),
              readingSearchForm: drift.Value('すもっぐ'),
              readingRomaji: drift.Value('sumoggu'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(2003200),
              reading: drift.Value('スモック'),
              readingSearchForm: drift.Value('すもっく'),
              readingRomaji: drift.Value('sumokku'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(2003200),
              reading: drift.Value('スモッグ'),
              readingSearchForm: drift.Value('すもっぐ'),
              readingRomaji: drift.Value('sumoggu'),
              info: drift.Value([ReadingInfo.searchOnlyForm]),
            ),
          ]);
          batch.insertAll(database.vocabDefinitions, [
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1073710),
              definition: drift.Value('smog'),
              waseieigo: drift.Value(false),
            ),
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(2003200),
              definition: drift.Value('smock'),
              waseieigo: drift.Value(false),
            ),
          ]);
        });

        final results = await service.getVocabByJapaneseTextToken(
          JapaneseTextToken(
            original: 'スモッグ',
            base: 'スモッグ',
            baseReading: 'スモッグ',
            rubyTextPairs: [const RubyTextPair(writing: 'スモッグ')],
          ),
        );

        expect(results.map((e) => e.id), [1073710]);

        await service.close();
      });

      test('Katakana token that is a search-only reading of another vocab',
          () async {
        final database = AppDatabase();
        final service = DictionaryService(database: database);
        await database.batch((batch) {
          batch.insertAll(database.vocabs, [
            const VocabsCompanion(
              id: drift.Value(1246850),
              common: drift.Value(true),
            ),
            const VocabsCompanion(id: drift.Value(2131810)),
          ]);
          batch.insertAll(database.vocabWritings, [
            const VocabWritingsCompanion(
              vocabId: drift.Value(1246850),
              writing: drift.Value('熊'),
              primaryPair: drift.Value(true),
            ),
            const VocabWritingsCompanion(
              vocabId: drift.Value(2131810),
              writing: drift.Value('隈'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabReadings, [
            const VocabReadingsCompanion(
              vocabId: drift.Value(1246850),
              reading: drift.Value('くま'),
              readingRomaji: drift.Value('kuma'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(1246850),
              reading: drift.Value('クマ'),
              readingSearchForm: drift.Value('くま'),
              readingRomaji: drift.Value('kuma'),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(2131810),
              reading: drift.Value('くま'),
              readingRomaji: drift.Value('kuma'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(2131810),
              reading: drift.Value('クマ'),
              readingSearchForm: drift.Value('くま'),
              readingRomaji: drift.Value('kuma'),
              info: drift.Value([ReadingInfo.searchOnlyForm]),
            ),
          ]);
          batch.insertAll(database.vocabDefinitions, [
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1246850),
              definition: drift.Value('bear'),
              waseieigo: drift.Value(false),
            ),
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(2131810),
              definition: drift.Value('corner; nook; recess'),
              miscInfo: drift.Value([MiscellaneousInfo.usuallyKanaAlone]),
              waseieigo: drift.Value(false),
            ),
          ]);
        });

        final results = await service.getVocabByJapaneseTextToken(
          JapaneseTextToken(
            original: 'クマ',
            base: 'クマ',
            baseReading: 'クマ',
            rubyTextPairs: [const RubyTextPair(writing: 'クマ')],
          ),
        );

        // The katakana spelling is only a regular reading of 熊, even though
        // both vocab have the regular hiragana reading くま
        expect(results.map((e) => e.id), [1246850]);

        await service.close();
      });

      test('Kana token that matches a reading with middle dots', () async {
        final database = AppDatabase();
        final service = DictionaryService(database: database);
        await database.batch((batch) {
          batch.insertAll(database.vocabs, [
            const VocabsCompanion(id: drift.Value(2196190)),
            const VocabsCompanion(id: drift.Value(5740788)),
          ]);
          batch.insertAll(database.vocabWritings, [
            const VocabWritingsCompanion(
              vocabId: drift.Value(2196190),
              writing: drift.Value('ＤＮＡ'),
              primaryPair: drift.Value(true),
            ),
            const VocabWritingsCompanion(
              vocabId: drift.Value(5740788),
              writing: drift.Value('ＤｅＮＡ'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabReadings, [
            const VocabReadingsCompanion(
              vocabId: drift.Value(2196190),
              reading: drift.Value('ディー・エヌ・エー'),
              readingSearchForm: drift.Value('でぃー・えぬ・えー'),
              readingRomaji: drift.Value('dii enu ee'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(2196190),
              reading: drift.Value('ディーエヌエー'),
              readingSearchForm: drift.Value('でぃーえぬえー'),
              readingRomaji: drift.Value('diienuee'),
              info: drift.Value([ReadingInfo.searchOnlyForm]),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(5740788),
              reading: drift.Value('ディーエヌエー'),
              readingSearchForm: drift.Value('でぃーえぬえー'),
              readingRomaji: drift.Value('diienuee'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabDefinitions, [
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(2196190),
              definition: drift.Value('deoxyribonucleic acid; DNA'),
              waseieigo: drift.Value(false),
            ),
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(5740788),
              definition: drift.Value('DeNA Co., Ltd.'),
              waseieigo: drift.Value(false),
            ),
          ]);
        });

        final results = await service.getVocabByJapaneseTextToken(
          JapaneseTextToken(
            original: 'ディーエヌエー',
            base: 'ディーエヌエー',
            baseReading: 'ディーエヌエー',
            rubyTextPairs: [const RubyTextPair(writing: 'ディーエヌエー')],
          ),
        );

        // The search-only form only removes the middle dots of a regular
        // reading, so it is not a reason to exclude the vocab
        expect(results.map((e) => e.id), unorderedEquals([2196190, 5740788]));

        await service.close();
      });

      test('Search-only writing of a vocab that ranks higher is kept',
          () async {
        final database = AppDatabase();
        final service = DictionaryService(database: database);
        await database.batch((batch) {
          batch.insertAll(database.vocabs, [
            const VocabsCompanion(
              id: drift.Value(1597790),
              pos: drift.Value([PartOfSpeech.verbGodanU]),
              common: drift.Value(true),
              frequencyScore: drift.Value(500),
            ),
            const VocabsCompanion(
              id: drift.Value(2830282),
              pos: drift.Value([PartOfSpeech.verbGodanU]),
            ),
          ]);
          batch.insertAll(database.vocabWritings, [
            const VocabWritingsCompanion(
              vocabId: drift.Value(1597790),
              writing: drift.Value('付き合う'),
              primaryPair: drift.Value(true),
            ),
            const VocabWritingsCompanion(
              vocabId: drift.Value(1597790),
              writing: drift.Value('つき合う'),
              info: drift.Value([WritingInfo.searchOnlyForm]),
            ),
            const VocabWritingsCompanion(
              vocabId: drift.Value(2830282),
              writing: drift.Value('突き合う'),
              primaryPair: drift.Value(true),
            ),
            const VocabWritingsCompanion(
              vocabId: drift.Value(2830282),
              writing: drift.Value('つき合う'),
            ),
          ]);
          batch.insertAll(database.vocabReadings, [
            const VocabReadingsCompanion(
              vocabId: drift.Value(1597790),
              reading: drift.Value('つきあう'),
              readingRomaji: drift.Value('tsukiau'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(2830282),
              reading: drift.Value('つきあう'),
              readingRomaji: drift.Value('tsukiau'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabDefinitions, [
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1597790),
              definition: drift.Value('to associate with'),
              waseieigo: drift.Value(false),
            ),
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(2830282),
              definition: drift.Value('to poke each other'),
              waseieigo: drift.Value(false),
            ),
          ]);
        });

        final results = await service.getVocabByJapaneseTextToken(
          JapaneseTextToken(
            original: 'つき合っ',
            base: 'つき合う',
            baseReading: 'ツキアウ',
            rubyTextPairs: [const RubyTextPair(writing: 'つき合っ')],
            pos: PartOfSpeech.verbGodanU,
          ),
        );

        expect(results.map((e) => e.id), [1597790, 2830282]);

        await service.close();
      });

      test('Search-only writing of a common vocab that ranks lower is kept',
          () async {
        final database = AppDatabase();
        final service = DictionaryService(database: database);
        await database.batch((batch) {
          batch.insertAll(database.vocabs, [
            const VocabsCompanion(
              id: drift.Value(1155400),
              common: drift.Value(true),
              frequencyScore: drift.Value(415116),
            ),
            const VocabsCompanion(
              id: drift.Value(1154340),
              common: drift.Value(true),
              frequencyScore: drift.Value(414806),
            ),
          ]);
          batch.insertAll(database.vocabWritings, [
            const VocabWritingsCompanion(
              vocabId: drift.Value(1155400),
              writing: drift.Value('位'),
              primaryPair: drift.Value(true),
            ),
            const VocabWritingsCompanion(
              vocabId: drift.Value(1154340),
              writing: drift.Value('位'),
              info: drift.Value([WritingInfo.searchOnlyForm]),
            ),
          ]);
          batch.insertAll(database.vocabReadings, [
            const VocabReadingsCompanion(
              vocabId: drift.Value(1155400),
              reading: drift.Value('くらい'),
              readingRomaji: drift.Value('kurai'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(1154340),
              reading: drift.Value('くらい'),
              readingRomaji: drift.Value('kurai'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabDefinitions, [
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1155400),
              definition: drift.Value('throne; crown'),
              waseieigo: drift.Value(false),
            ),
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1154340),
              definition: drift.Value('approximately; about'),
              waseieigo: drift.Value(false),
            ),
          ]);
        });

        final results = await service.getVocabByJapaneseTextToken(
          JapaneseTextToken(
            original: '位',
            base: '位',
            baseReading: 'クライ',
            rubyTextPairs: [const RubyTextPair(writing: '位', reading: 'くらい')],
          ),
        );

        // どの位 uses the search-only form of くらい
        expect(results.map((e) => e.id), [1155400, 1154340]);

        await service.close();
      });

      test('Kana token of a noun ranks vocab by frequency', () async {
        final database = AppDatabase();
        final service = DictionaryService(database: database);
        await database.batch((batch) {
          batch.insertAll(database.vocabs, [
            const VocabsCompanion(
              id: drift.Value(1343100),
              common: drift.Value(true),
              frequencyScore: drift.Value(415189),
            ),
            const VocabsCompanion(
              id: drift.Value(2264910),
              frequencyScore: drift.Value(366731),
            ),
          ]);
          batch.insertAll(database.vocabWritings, [
            const VocabWritingsCompanion(
              vocabId: drift.Value(1343100),
              writing: drift.Value('所'),
              primaryPair: drift.Value(true),
            ),
            const VocabWritingsCompanion(
              vocabId: drift.Value(2264910),
              writing: drift.Value('野老'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabReadings, [
            const VocabReadingsCompanion(
              vocabId: drift.Value(1343100),
              reading: drift.Value('ところ'),
              readingRomaji: drift.Value('tokoro'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(2264910),
              reading: drift.Value('ところ'),
              readingRomaji: drift.Value('tokoro'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabDefinitions, [
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1343100),
              definition: drift.Value('place'),
              waseieigo: drift.Value(false),
            ),
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(2264910),
              definition: drift.Value('Dioscorea tokoro'),
              miscInfo: drift.Value([MiscellaneousInfo.usuallyKanaAlone]),
              waseieigo: drift.Value(false),
            ),
          ]);
        });

        final results = await service.getVocabByJapaneseTextToken(
          JapaneseTextToken(
            original: 'ところ',
            base: 'ところ',
            baseReading: 'トコロ',
            rubyTextPairs: [const RubyTextPair(writing: 'ところ')],
          ),
        );

        // Being usually written with kana does not put the rare 野老 first
        expect(results.map((e) => e.id), [1343100, 2264910]);

        await service.close();
      });

      test('Kana token of a function word prefers vocab written with kana',
          () async {
        final database = AppDatabase();
        final service = DictionaryService(database: database);
        await database.batch((batch) {
          batch.insertAll(database.vocabs, [
            const VocabsCompanion(
              id: drift.Value(2017560),
              common: drift.Value(true),
              frequencyScore: drift.Value(410994),
            ),
            const VocabsCompanion(
              id: drift.Value(1409800),
              common: drift.Value(true),
              frequencyScore: drift.Value(412013),
            ),
          ]);
          batch.insertAll(database.vocabWritings, [
            const VocabWritingsCompanion(
              vocabId: drift.Value(1409800),
              writing: drift.Value('対'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabReadings, [
            const VocabReadingsCompanion(
              vocabId: drift.Value(2017560),
              reading: drift.Value('たい'),
              readingRomaji: drift.Value('tai'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(1409800),
              reading: drift.Value('たい'),
              readingRomaji: drift.Value('tai'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabDefinitions, [
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(2017560),
              definition: drift.Value('want to do'),
              waseieigo: drift.Value(false),
            ),
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1409800),
              definition: drift.Value('versus'),
              waseieigo: drift.Value(false),
            ),
          ]);
        });

        final results = await service.getVocabByJapaneseTextToken(
          JapaneseTextToken(
            original: 'たい',
            base: 'たい',
            baseReading: 'タイ',
            rubyTextPairs: [const RubyTextPair(writing: 'たい')],
            pos: PartOfSpeech.auxiliary,
          ),
        );

        // The auxiliary is kept even though 対 ranks higher
        expect(results.map((e) => e.id), [2017560]);

        await service.close();
      });

      test('Kana token of a pronoun prefers vocab written with kana', () async {
        final database = AppDatabase();
        final service = DictionaryService(database: database);
        await database.batch((batch) {
          batch.insertAll(database.vocabs, [
            const VocabsCompanion(
              id: drift.Value(1000580),
              pos: drift.Value([PartOfSpeech.pronoun]),
              common: drift.Value(true),
              frequencyScore: drift.Value(415220),
            ),
            const VocabsCompanion(
              id: drift.Value(1196670),
              pos: drift.Value([PartOfSpeech.pronoun]),
              common: drift.Value(true),
              frequencyScore: drift.Value(411279),
            ),
          ]);
          batch.insertAll(database.vocabWritings, [
            const VocabWritingsCompanion(
              vocabId: drift.Value(1000580),
              writing: drift.Value('彼'),
              primaryPair: drift.Value(true),
            ),
            const VocabWritingsCompanion(
              vocabId: drift.Value(1196670),
              writing: drift.Value('我'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabReadings, [
            const VocabReadingsCompanion(
              vocabId: drift.Value(1000580),
              reading: drift.Value('あれ'),
              readingRomaji: drift.Value('are'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(1196670),
              reading: drift.Value('われ'),
              readingRomaji: drift.Value('ware'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(1196670),
              reading: drift.Value('あれ'),
              readingRomaji: drift.Value('are'),
            ),
          ]);
          batch.insertAll(database.vocabDefinitions, [
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1000580),
              definition: drift.Value('that; that thing'),
              miscInfo: drift.Value([MiscellaneousInfo.usuallyKanaAlone]),
              waseieigo: drift.Value(false),
            ),
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1196670),
              definition: drift.Value('I; me'),
              waseieigo: drift.Value(false),
            ),
          ]);
        });

        final results = await service.getVocabByJapaneseTextToken(
          JapaneseTextToken(
            original: 'あれ',
            base: 'あれ',
            baseReading: 'アレ',
            rubyTextPairs: [const RubyTextPair(writing: 'あれ')],
            pos: PartOfSpeech.pronoun,
          ),
        );

        // 我 is also a pronoun but あれ is only one of its old readings
        expect(results.map((e) => e.id), [1000580]);

        await service.close();
      });

      test('Kana token that another vocab only matches in different kana',
          () async {
        final database = AppDatabase();
        final service = DictionaryService(database: database);
        await database.batch((batch) {
          batch.insertAll(database.vocabs, [
            const VocabsCompanion(
              id: drift.Value(1407980),
              common: drift.Value(true),
              frequencyScore: drift.Value(414041),
            ),
            const VocabsCompanion(
              id: drift.Value(2198520),
              frequencyScore: drift.Value(329072),
            ),
          ]);
          batch.insertAll(database.vocabWritings, [
            const VocabWritingsCompanion(
              vocabId: drift.Value(1407980),
              writing: drift.Value('多分'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabReadings, [
            const VocabReadingsCompanion(
              vocabId: drift.Value(1407980),
              reading: drift.Value('たぶん'),
              readingRomaji: drift.Value('tabun'),
              primaryPair: drift.Value(true),
            ),
            const VocabReadingsCompanion(
              vocabId: drift.Value(2198520),
              reading: drift.Value('タブン'),
              readingSearchForm: drift.Value('たぶん'),
              readingRomaji: drift.Value('tabun'),
              primaryPair: drift.Value(true),
            ),
          ]);
          batch.insertAll(database.vocabDefinitions, [
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(1407980),
              definition: drift.Value('probably'),
              waseieigo: drift.Value(false),
            ),
            const VocabDefinitionsCompanion(
              vocabId: drift.Value(2198520),
              definition: drift.Value('tabun (nerve agent)'),
              waseieigo: drift.Value(false),
            ),
          ]);
        });

        final results = await service.getVocabByJapaneseTextToken(
          JapaneseTextToken(
            original: 'たぶん',
            base: 'たぶん',
            baseReading: 'タブン',
            rubyTextPairs: [const RubyTextPair(writing: 'たぶん')],
            pos: PartOfSpeech.adverb,
          ),
        );

        // Katakana タブン is not kept for hiragana たぶん even though it is only
        // written with kana
        expect(results.map((e) => e.id), [1407980]);

        await service.close();
      });
    });

    group('getFlashcardSetFlashcards', () {
      late DictionaryService dictionaryService;

      setUp(() async {
        dictionaryService = await setUpDictionaryData();
      });

      tearDown(() async {
        await dictionaryService.close();
      });

      test('Lists overlap', () async {
        // Create my dictionary list that overlaps with predefined dictionary list
        final dictionaryList =
            await dictionaryService.createMyDictionaryList('list');
        for (int i = 3; i <= 10; i++) {
          await dictionaryService.addToMyDictionaryList(
            dictionaryList,
            await dictionaryService.getVocab(i),
          );
        }

        // Create flashcard set and add the dictionary lists
        final flashcardSet = await dictionaryService.createFlashcardSet('set');
        flashcardSet.myDictionaryLists.add(dictionaryList.id);
        flashcardSet.predefinedDictionaryLists.add(0);
        await dictionaryService.updateFlashcardSet(flashcardSet);

        // Get flashcards
        final flashcards =
            await dictionaryService.getFlashcardSetFlashcards(flashcardSet);

        expect(flashcards.length, 10);
      });

      test('Japanese front type spaced repetition data', () async {
        // Add spaced repetition data for 4 of the 5 vocab in the predefined dictionary list
        for (int i = 1; i < 5; i++) {
          await dictionaryService.setSpacedRepetitionData(
            SpacedRepetitionData.initial(
              dictionaryItem: await dictionaryService.getVocab(i),
              frontType: FrontType.japanese,
            ),
          );
        }

        // Create flashcard set and add the predefined dictionary list
        final flashcardSet = await dictionaryService.createFlashcardSet('set');
        flashcardSet.predefinedDictionaryLists.add(0);
        await dictionaryService.updateFlashcardSet(flashcardSet);

        // Get flashcards
        final flashcards =
            await dictionaryService.getFlashcardSetFlashcards(flashcardSet);

        expect(flashcards.length, 5);
        expect(flashcards[0].spacedRepetitionData, isNotNull);
        expect(flashcards[1].spacedRepetitionData, isNotNull);
        expect(flashcards[2].spacedRepetitionData, isNotNull);
        expect(flashcards[3].spacedRepetitionData, isNotNull);
        expect(flashcards[4].spacedRepetitionData, null);
      });

      test('English front type spaced repetition data', () async {
        // Add spaced repetition data for 4 of the 5 vocab in the predefined dictionary list
        for (int i = 1; i < 5; i++) {
          await dictionaryService.setSpacedRepetitionData(
            SpacedRepetitionData.initial(
              dictionaryItem: await dictionaryService.getVocab(i),
              frontType: FrontType.english,
            ),
          );
        }
        // Also add Japanese front spaced repetition data that should not be loaded
        for (int i = 1; i < 5; i++) {
          await dictionaryService.setSpacedRepetitionData(
            SpacedRepetitionData.initial(
              dictionaryItem: await dictionaryService.getVocab(i),
              frontType: FrontType.japanese,
            ),
          );
        }

        // Create flashcard set and add the predefined dictionary list
        final flashcardSet = await dictionaryService.createFlashcardSet('set');
        flashcardSet.frontType = FrontType.english;
        flashcardSet.predefinedDictionaryLists.add(0);
        await dictionaryService.updateFlashcardSet(flashcardSet);

        // Get flashcards
        final flashcards =
            await dictionaryService.getFlashcardSetFlashcards(flashcardSet);

        expect(flashcards.length, 5);
        expect(
          flashcards[0].spacedRepetitionData!.frontType,
          FrontType.english,
        );
        expect(
          flashcards[1].spacedRepetitionData!.frontType,
          FrontType.english,
        );
        expect(
          flashcards[2].spacedRepetitionData!.frontType,
          FrontType.english,
        );
        expect(
          flashcards[3].spacedRepetitionData!.frontType,
          FrontType.english,
        );
        expect(flashcards[4].spacedRepetitionData, null);
      });

      test('Mismatched front type spaced repetition data', () async {
        // Add spaced repetition data for 4 of the 5 vocab in the predefined dictionary list
        for (int i = 1; i < 5; i++) {
          await dictionaryService.setSpacedRepetitionData(
            SpacedRepetitionData.initial(
              dictionaryItem: await dictionaryService.getVocab(i),
              frontType: FrontType.english,
            ),
          );
        }

        // Create flashcard set and add the predefined dictionary list
        final flashcardSet = await dictionaryService.createFlashcardSet('set');
        flashcardSet.predefinedDictionaryLists.add(0);
        await dictionaryService.updateFlashcardSet(flashcardSet);

        // Get flashcards
        final flashcards =
            await dictionaryService.getFlashcardSetFlashcards(flashcardSet);

        expect(flashcards.length, 5);
        expect(flashcards[0].spacedRepetitionData, null);
        expect(flashcards[1].spacedRepetitionData, null);
        expect(flashcards[2].spacedRepetitionData, null);
        expect(flashcards[3].spacedRepetitionData, null);
        expect(flashcards[4].spacedRepetitionData, null);
      });
    });

    test('resetFlashcardSetSpacedRepetitionData', () async {
      final dictionaryService = await setUpDictionaryData();

      // Add spaced repetition data for 4 of the 5 vocab in the predefined dictionary list
      for (int i = 1; i < 5; i++) {
        await dictionaryService.setSpacedRepetitionData(
          SpacedRepetitionData.initial(
            dictionaryItem: await dictionaryService.getVocab(i),
            frontType: FrontType.japanese,
          ),
        );
      }
      // Data with a different front type that should not be deleted
      await dictionaryService.setSpacedRepetitionData(
        SpacedRepetitionData.initial(
          dictionaryItem: await dictionaryService.getVocab(1),
          frontType: FrontType.english,
        ),
      );
      // Data for vocab not in the flashcard set that should not be deleted
      await dictionaryService.setSpacedRepetitionData(
        SpacedRepetitionData.initial(
          dictionaryItem: await dictionaryService.getVocab(6),
          frontType: FrontType.japanese,
        ),
      );

      // Create flashcard set with a streak and report
      final flashcardSet = await dictionaryService.createFlashcardSet('set');
      flashcardSet.predefinedDictionaryLists.add(0);
      flashcardSet.streak = 3;
      await dictionaryService.updateFlashcardSet(flashcardSet);
      await dictionaryService.createFlashcardSetReport(
        flashcardSet,
        DateTime.now().toInt(),
      );

      expect(
        await dictionaryService
            .resetFlashcardSetSpacedRepetitionData(flashcardSet),
        true,
      );

      // Spaced repetition data of the flashcard set was deleted
      final flashcards =
          await dictionaryService.getFlashcardSetFlashcards(flashcardSet);
      expect(flashcards.length, 5);
      for (final flashcard in flashcards) {
        expect(flashcard.spacedRepetitionData, null);
      }

      // Other spaced repetition data was kept
      expect(
        (await dictionaryService.getVocab(1, frontType: FrontType.english))
            .spacedRepetitionData,
        isNotNull,
      );
      expect(
        (await dictionaryService.getVocab(6, frontType: FrontType.japanese))
            .spacedRepetitionData,
        isNotNull,
      );

      // Reports were deleted and streak was reset
      expect(
        await dictionaryService.getRecentFlashcardSetReport(flashcardSet),
        null,
      );
      final flashcardSets = await dictionaryService.getFlashcardSets();
      expect(flashcardSets.length, 1);
      expect(flashcardSets[0].streak, 0);

      await dictionaryService.close();
    });

    group('spaceOutFlashcards', () {
      // Due flashcards per day starting from today after spacing them out
      final cases = [
        // Not enough to space out
        (150, [150, ...List.filled(13, 0)]),
        // Fewer extra flashcards than days
        (160, [150, ...List.filled(10, 1), ...List.filled(3, 0)]),
        // Earlier days get the remainder
        (170, [150, ...List.filled(7, 2), ...List.filled(6, 1)]),
        (305, [150, ...List.filled(12, 12), 11]),
        // Evenly divisible
        (345, [150, ...List.filled(13, 15)]),
      ];

      for (final (dueCount, expectedCounts) in cases) {
        test('$dueCount due flashcards', () async {
          final dictionaryService =
              await setUpDictionaryData(vocabToCreate: dueCount);
          final ids = List.generate(dueCount, (i) => i + 1);

          final dueFlashcards = await dictionaryService.getVocabList(
            ids,
            frontType: FrontType.japanese,
          );
          for (final flashcard in dueFlashcards) {
            flashcard.spacedRepetitionData = SpacedRepetitionData.initial(
              dictionaryItem: flashcard,
              frontType: FrontType.japanese,
            ).copyWith(
              interval: 1,
              repetitions: 1,
              dueDate: DateTime.now().toInt(),
              totalAnswers: 1,
            );
            await dictionaryService
                .setSpacedRepetitionData(flashcard.spacedRepetitionData!);
          }

          await dictionaryService.spaceOutFlashcards(dueFlashcards);

          // Flashcards that were spaced out are removed from the list
          expect(dueFlashcards.length, expectedCounts[0]);

          final today = DateTime.now();
          final dates = [
            for (int i = 0; i < 14; i++)
              DateTime(today.year, today.month, today.day + i).toInt(),
          ];
          final dueDateCounts = List.filled(14, 0);
          for (final flashcard in await dictionaryService.getVocabList(
            ids,
            frontType: FrontType.japanese,
          )) {
            final dueDate = flashcard.spacedRepetitionData!.dueDate!;
            expect(dates, contains(dueDate));
            dueDateCounts[dates.indexOf(dueDate)]++;
          }
          expect(dueDateCounts, expectedCounts);

          await dictionaryService.close();
        });
      }
    });

    test('resetFlashcardSetSpacedRepetitionData - failed reset', () async {
      final dictionaryService = await setUpDictionaryData();

      final flashcardSet = await dictionaryService.createFlashcardSet('set');
      flashcardSet.predefinedDictionaryLists.add(0);
      flashcardSet.streak = 3;
      await dictionaryService.updateFlashcardSet(flashcardSet);
      final timestamp = flashcardSet.timestamp;

      // Closing the database makes the reset fail
      await dictionaryService.close();

      expect(
        await dictionaryService
            .resetFlashcardSetSpacedRepetitionData(flashcardSet),
        false,
      );

      // Flashcard set was restored
      expect(flashcardSet.streak, 3);
      expect(flashcardSet.timestamp, timestamp);
    });

    test('restoreFromBackup', () async {
      final service = await setUpDictionaryData();

      // Create initial data
      // Create my dictionary list
      final dictionaryList = await service.createMyDictionaryList('list1');
      await service.addToMyDictionaryList(
        dictionaryList,
        await service.getVocab(2),
      );
      await service.addToMyDictionaryList(
        dictionaryList,
        (await service.getKanji('二'))!,
      );

      // Create flashcard set
      final flashcardSet = await service.createFlashcardSet('set1');
      flashcardSet.myDictionaryLists.add(dictionaryList.id);
      await service.updateFlashcardSet(flashcardSet);

      // Create spaced repetition data
      await service.setSpacedRepetitionData(
        SpacedRepetitionData.initial(
          dictionaryItem: await service.getVocab(2),
          frontType: FrontType.japanese,
        ),
      );

      // Create search history
      await service.setSearchHistoryItem(
        const SearchHistoryItem(id: 0, searchText: 'search'),
      );

      // Create text analysis history
      await service.setTextAnalysisHistoryItem(
        const TextAnalysisHistoryItem(id: 0, analysisText: 'analysis!'),
      );

      // Create notes
      await service.setVocabNote(2, 'vocab note');
      await service.setKanjiNote('二'.kanjiCodePoint(), 'kanji note');

      // Export data
      String path = (await service.exportUserData())!;
      final file = File(path);

      // Create/modify existing data that will be overwritten
      // My dictionary list
      await service.addToMyDictionaryList(
        dictionaryList,
        await service.getVocab(3),
      );
      await service.addToMyDictionaryList(
        dictionaryList,
        (await service.getKanji('三'))!,
      );
      await service.renameMyDictionaryList(dictionaryList, 'new name');

      // Flashcard set
      flashcardSet.name = 'set name change';
      await service.updateFlashcardSet(flashcardSet);

      // Create spaced repetition data
      await service.setSpacedRepetitionData(
        SpacedRepetitionData.initial(
          dictionaryItem: await service.getVocab(3),
          frontType: FrontType.japanese,
        ).copyWith(interval: 1),
      );
      await service.setSpacedRepetitionData(
        SpacedRepetitionData.initial(
          dictionaryItem: (await service.getKanji('二'))!,
          frontType: FrontType.japanese,
        ).copyWith(interval: 4),
      );
      await service.setSpacedRepetitionData(
        SpacedRepetitionData.initial(
          dictionaryItem: (await service.getKanji('三'))!,
          frontType: FrontType.english,
        ).copyWith(interval: 4),
      );

      // Create search history
      await service.setSearchHistoryItem(
        const SearchHistoryItem(id: 1, searchText: 'newer'),
      );

      // Create text analysis history
      await service.setTextAnalysisHistoryItem(
        const TextAnalysisHistoryItem(id: 1, analysisText: 'newer!'),
      );

      // Modify existing note and create new notes that should be removed
      await service.setVocabNote(2, 'changed vocab note');
      await service.setVocabNote(3, 'new vocab note');
      await service.setKanjiNote('二'.kanjiCodePoint(), 'changed kanji note');
      await service.setKanjiNote('三'.kanjiCodePoint(), 'new kanji note');

      // Restore from backup
      await service.restoreFromBackup(file.path);

      // Verify contents
      final myDictionaryLists = await service.getAllMyDictionaryLists();
      expect(myDictionaryLists.length, 1);
      expect(myDictionaryLists[0].name, 'list1');
      final myDictionaryListItems =
          await service.getMyDictionaryListItems(myDictionaryLists[0]);
      expect(myDictionaryListItems.vocabIds, [2]);
      expect(myDictionaryListItems.kanjiIds, ['二'.kanjiCodePoint()]);

      final flashcardSets = await service.getFlashcardSets();
      expect(flashcardSets.length, 1);
      expect(flashcardSets[0].name, 'set1');
      final flashcards =
          await service.getFlashcardSetFlashcards(flashcardSets[0]);
      expect(flashcards.length, 2);
      expect(flashcards[0].id, 2);
      expect(flashcards[0].spacedRepetitionData, isNotNull);
      expect(flashcards[1].id, '二'.kanjiCodePoint());
      expect(flashcards[1].spacedRepetitionData, null);

      final searchHistory = await service.getSearchHistory();
      expect(searchHistory.length, 1);
      expect(searchHistory[0].searchText, 'search');

      final textAnalysisHistory = await service.getTextAnalysisHistory();
      expect(textAnalysisHistory.length, 1);
      expect(textAnalysisHistory[0].analysisText, 'analysis!');

      expect((await service.getVocab(2)).note, 'vocab note');
      expect((await service.getVocab(3)).note, null);
      expect((await service.getKanji('二'))?.note, 'kanji note');
      expect((await service.getKanji('三'))?.note, null);

      // Cleanup
      await service.close();
    });

    test('restoreFromBackup - failed restore does not delete user data',
        () async {
      final service = await setUpDictionaryData();

      // Create initial user data
      await service.createMyDictionaryList('list1');

      // Export a valid backup, then corrupt it so the import will fail
      final exportPath = (await service.exportUserData())!;
      final backupMap =
          jsonDecode(await File(exportPath).readAsString()) as Map;
      backupMap[SagaseDictionaryConstants.backupMyDictionaryLists] = [
        'not valid backup json',
      ];
      final corruptedFile = File(path.join(
        (await path_provider.getApplicationCacheDirectory()).path,
        'corrupted.sagase',
      ));
      await corruptedFile.writeAsString(jsonEncode(backupMap));

      // Restore should fail
      final result = await service.restoreFromBackup(corruptedFile.path);
      expect(result, false);

      // Verify original user data
      final myDictionaryLists = await service.getAllMyDictionaryLists();
      expect(myDictionaryLists.length, 1);
      expect(myDictionaryLists[0].name, 'list1');

      // Cleanup
      await service.close();
    });

    test('exportUserData/importUserData - empty', () async {
      final service = await setUpDictionaryData();

      String path = (await service.exportUserData())!;
      final file = File(path);

      // Check file content
      String backupContent = await file.readAsString();
      Map<String, dynamic> map = jsonDecode(backupContent);

      expect(
        map[SagaseDictionaryConstants.exportType],
        SagaseDictionaryConstants.exportTypeBackup,
      );
      expect(
        map[SagaseDictionaryConstants.backupDictionaryVersion],
        SagaseDictionaryConstants.dictionaryVersion,
      );
      expect(
        DateTime.fromMillisecondsSinceEpoch(
                map[SagaseDictionaryConstants.backupTimestamp])
            .isDifferentDay(DateTime.now()),
        false,
      );
      expect(
        map[SagaseDictionaryConstants.backupMyDictionaryLists],
        isEmpty,
      );
      expect(
        map[SagaseDictionaryConstants.backupFlashcardSets],
        isEmpty,
      );
      expect(
        map[SagaseDictionaryConstants.backupFlashcardSetReports],
        isEmpty,
      );
      expect(
        map[SagaseDictionaryConstants.backupVocabSpacedRepetitionData],
        isEmpty,
      );
      expect(
        map[SagaseDictionaryConstants.backupVocabSpacedRepetitionDataEnglish],
        isEmpty,
      );
      expect(
        map[SagaseDictionaryConstants.backupKanjiSpacedRepetitionData],
        isEmpty,
      );
      expect(
        map[SagaseDictionaryConstants.backupKanjiSpacedRepetitionDataEnglish],
        isEmpty,
      );
      expect(
        map[SagaseDictionaryConstants.backupSearchHistory],
        isEmpty,
      );
      expect(
        map[SagaseDictionaryConstants.backupTextAnalysisHistory],
        isEmpty,
      );
      expect(
        map[SagaseDictionaryConstants.backupVocabNotes],
        isEmpty,
      );
      expect(
        map[SagaseDictionaryConstants.backupKanjiNotes],
        isEmpty,
      );

      // Import the backup
      await service.importUserData(path);

      expect(
        await service.getAllMyDictionaryLists(),
        isEmpty,
      );
      expect(
        await service.getFlashcardSets(),
        isEmpty,
      );
      expect(
        await service.getSearchHistory(),
        isEmpty,
      );
      expect(
        await service.getTextAnalysisHistory(),
        isEmpty,
      );

      // Cleanup
      await service.close();
    });

    test('exportUserData/importUserData - with data', () async {
      final service = await setUpDictionaryData();

      // Create my dictionary list
      final dictionaryList = await service.createMyDictionaryList('list1');
      await service.addToMyDictionaryList(
        dictionaryList,
        await service.getVocab(2),
      );
      await service.addToMyDictionaryList(
        dictionaryList,
        await service.getVocab(3),
      );
      await service.addToMyDictionaryList(
        dictionaryList,
        (await service.getKanji('二'))!,
      );
      await service.addToMyDictionaryList(
        dictionaryList,
        (await service.getKanji('三'))!,
      );
      await service.addToMyDictionaryList(
        dictionaryList,
        (await service.getGrammar(1)),
      );

      // Create flashcard set
      final flashcardSet = await service.createFlashcardSet('set1');
      flashcardSet.myDictionaryLists.add(dictionaryList.id);
      flashcardSet.vocabShowReading = true;
      await service.updateFlashcardSet(flashcardSet);

      // Create flashcard set reports
      await service.createFlashcardSetReport(flashcardSet, 20240920);

      // Create spaced repetition data
      await service.setSpacedRepetitionData(
        SpacedRepetitionData.initial(
          dictionaryItem: await service.getVocab(2),
          frontType: FrontType.japanese,
        ),
      );
      await service.setSpacedRepetitionData(
        SpacedRepetitionData.initial(
          dictionaryItem: await service.getVocab(3),
          frontType: FrontType.japanese,
        ).copyWith(interval: 1),
      );
      await service.setSpacedRepetitionData(
        SpacedRepetitionData.initial(
          dictionaryItem: await service.getVocab(3),
          frontType: FrontType.english,
        ).copyWith(interval: 2),
      );
      await service.setSpacedRepetitionData(
        SpacedRepetitionData.initial(
          dictionaryItem: (await service.getKanji('三'))!,
          frontType: FrontType.japanese,
        ).copyWith(interval: 3),
      );
      await service.setSpacedRepetitionData(
        SpacedRepetitionData.initial(
          dictionaryItem: (await service.getKanji('三'))!,
          frontType: FrontType.english,
        ).copyWith(interval: 4),
      );

      // Create search history
      await service.setSearchHistoryItem(
        const SearchHistoryItem(id: 0, searchText: 'older'),
      );
      await service.setSearchHistoryItem(
        const SearchHistoryItem(id: 1, searchText: 'newer'),
      );

      // Create text analysis history
      await service.setTextAnalysisHistoryItem(
        const TextAnalysisHistoryItem(id: 0, analysisText: 'older!'),
      );
      await service.setTextAnalysisHistoryItem(
        const TextAnalysisHistoryItem(id: 1, analysisText: 'newer!'),
      );

      // Create vocab and kanji notes
      await service.setVocabNote(1, 'This is a note');
      await service.setKanjiNote('四'.kanjiCodePoint(), 'Important thing');

      // Export data and validate contents
      String path = (await service.exportUserData())!;
      final file = File(path);

      final userBackup = UserBackup.fromBackupJson(await file.readAsString());

      // Basic data
      expect(userBackup, isNotNull);
      expect(
        userBackup!.dictionaryVersion,
        SagaseDictionaryConstants.dictionaryVersion,
      );
      expect(userBackup.timestamp.isDifferentDay(DateTime.now()), false);

      // My dictionary list
      expect(userBackup.myDictionaryLists.length, 1);
      final myList =
          MyDictionaryList.fromBackupJson(userBackup.myDictionaryLists[0]);
      expect(myList.name, 'list1');
      expect(myList.timestamp.isDifferentDay(DateTime.now()), false);
      expect(myList.vocab, [3, 2]);
      expect(myList.kanji, ['三'.kanjiCodePoint(), '二'.kanjiCodePoint()]);
      expect(myList.grammar, [1]);

      // Flashcard set
      expect(userBackup.flashcardSets.length, 1);
      final set = FlashcardSet.fromBackupJson(userBackup.flashcardSets[0]);
      expect(set.myDictionaryLists.length, 1);
      expect(set.name, 'set1');
      expect(set.usingSpacedRepetition, true);
      expect(set.frontType, FrontType.japanese);
      expect(set.vocabShowReading, true);

      // Flashcard set reports
      expect(userBackup.flashcardSetReports.length, 1);
      final report = FlashcardSetReport.fromBackupJson(
        userBackup.flashcardSetReports[0],
      );
      expect(report.flashcardSetId, set.id);
      expect(report.date, 20240920);

      // Spaced repetition data
      expect(userBackup.spacedRepetitionData.length, 5);

      final data1 = SpacedRepetitionData.fromBackupJson(
          jsonDecode(userBackup.spacedRepetitionData[0]));
      expect(data1.itemId, 2);
      expect(data1.itemType, DictionaryItemType.vocab);
      expect(data1.frontType, FrontType.japanese);
      expect(data1.interval, 0);

      final data2 = SpacedRepetitionData.fromBackupJson(
          jsonDecode(userBackup.spacedRepetitionData[1]));
      expect(data2.itemId, 3);
      expect(data2.itemType, DictionaryItemType.vocab);
      expect(data2.frontType, FrontType.japanese);
      expect(data2.interval, 1);

      final data3 = SpacedRepetitionData.fromBackupJson(
          jsonDecode(userBackup.spacedRepetitionData[2]));
      expect(data3.itemId, 3);
      expect(data3.itemType, DictionaryItemType.vocab);
      expect(data3.frontType, FrontType.english);
      expect(data3.interval, 2);

      final data4 = SpacedRepetitionData.fromBackupJson(
          jsonDecode(userBackup.spacedRepetitionData[3]));
      expect(data4.itemId, '三'.kanjiCodePoint());
      expect(data4.itemType, DictionaryItemType.kanji);
      expect(data4.frontType, FrontType.japanese);
      expect(data4.interval, 3);

      final data5 = SpacedRepetitionData.fromBackupJson(
          jsonDecode(userBackup.spacedRepetitionData[4]));
      expect(data5.itemId, '三'.kanjiCodePoint());
      expect(data5.itemType, DictionaryItemType.kanji);
      expect(data5.frontType, FrontType.english);
      expect(data5.interval, 4);

      // Search history
      expect(userBackup.searchHistory, ['newer', 'older']);

      // Text analysis history
      expect(userBackup.textAnalysisHistory, ['newer!', 'older!']);

      // Close original service
      await service.close();

      // Create new instance of dictionary service and import data
      final newService = await setUpDictionaryData();
      final result = await newService.importUserData(path);

      expect(result, true);

      // My dictionary lists
      final dictionaryLists = await newService.getAllMyDictionaryLists();
      expect(dictionaryLists.length, 1);
      expect(dictionaryLists[0].name, 'list1');
      final dictionaryListItems =
          await newService.getMyDictionaryListItems(dictionaryLists[0]);
      expect(dictionaryListItems.vocabIds, [3, 2]);
      expect(dictionaryListItems.kanjiIds,
          ['三'.kanjiCodePoint(), '二'.kanjiCodePoint()]);
      expect(dictionaryListItems.grammarIds, [1]);

      // Flashcard sets
      final flashcardSets = await newService.getFlashcardSets();
      expect(flashcardSets.length, 1);
      expect(flashcardSets[0].name, 'set1');
      expect(flashcardSets[0].usingSpacedRepetition, true);
      expect(flashcardSets[0].vocabShowReading, true);
      expect(flashcardSets[0].predefinedDictionaryLists.length, 0);
      expect(flashcardSets[0].myDictionaryLists.length, 1);

      // Flashcard set reports
      final flashcardSetReport =
          await newService.getFlashcardSetReport(flashcardSet, 20240920);
      expect(flashcardSetReport!.flashcardSetId, flashcardSets[0].id);
      expect(flashcardSetReport.date, 20240920);

      // Spaced repetition data
      var vocabList = await newService
          .getVocabList([1, 2, 3], frontType: FrontType.japanese);
      expect(vocabList[0].spacedRepetitionData, null);
      expect(vocabList[1].spacedRepetitionData!.interval, 0);
      expect(vocabList[2].spacedRepetitionData!.interval, 1);
      vocabList =
          await newService.getVocabList([2, 3], frontType: FrontType.english);
      expect(vocabList[0].spacedRepetitionData, null);
      expect(vocabList[1].spacedRepetitionData!.interval, 2);

      var kanjiList = await newService.getKanjiList(
        ['二'.kanjiCodePoint(), '三'.kanjiCodePoint()],
        frontType: FrontType.japanese,
      );
      expect(kanjiList[0].spacedRepetitionData, null);
      expect(kanjiList[1].spacedRepetitionData!.interval, 3);
      kanjiList = await newService.getKanjiList(
        ['二'.kanjiCodePoint(), '三'.kanjiCodePoint()],
        frontType: FrontType.english,
      );
      expect(kanjiList[0].spacedRepetitionData, null);
      expect(kanjiList[1].spacedRepetitionData!.interval, 4);

      // Search history
      final searchHistory = await newService.getSearchHistory();
      expect(searchHistory.length, 2);
      expect(searchHistory[0].searchText, 'newer');
      expect(searchHistory[1].searchText, 'older');

      // Text analysis history
      final textAnalysisHistory = await newService.getTextAnalysisHistory();
      expect(textAnalysisHistory.length, 2);
      expect(textAnalysisHistory[0].analysisText, 'newer!');
      expect(textAnalysisHistory[1].analysisText, 'older!');

      // Vocab and kanji notes
      final vocabWithNote = await newService.getVocab(1);
      expect(vocabWithNote.note, 'This is a note');
      final kanjiWithNote = await newService.getKanji('四');
      expect(kanjiWithNote!.note, 'Important thing');

      // Cleanup
      await newService.close();
    });

    test('importUserData - old spaced repetition data format (v15)', () async {
      final service = await setUpDictionaryData();

      // Use export data from old spaced repetition data format
      final file = File('test/fixtures/export_version_15.json');
      expect(file.existsSync(), true);

      // Import the backup
      await service.importUserData(file.path);

      // Validate spaced repetition data
      var vocabList =
          await service.getVocabList([1, 2, 3], frontType: FrontType.japanese);
      expect(vocabList[0].spacedRepetitionData, null);
      expect(vocabList[1].spacedRepetitionData!.interval, 0);
      expect(vocabList[2].spacedRepetitionData!.interval, 1);
      vocabList =
          await service.getVocabList([2, 3], frontType: FrontType.english);
      expect(vocabList[0].spacedRepetitionData, null);
      expect(vocabList[1].spacedRepetitionData!.interval, 2);

      var kanjiList = await service.getKanjiList(
        ['二'.kanjiCodePoint(), '三'.kanjiCodePoint()],
        frontType: FrontType.japanese,
      );
      expect(kanjiList[0].spacedRepetitionData, null);
      expect(kanjiList[1].spacedRepetitionData!.interval, 3);
      kanjiList = await service.getKanjiList(
        ['二'.kanjiCodePoint(), '三'.kanjiCodePoint()],
        frontType: FrontType.english,
      );
      expect(kanjiList[0].spacedRepetitionData, null);
      expect(kanjiList[1].spacedRepetitionData!.interval, 4);

      // Cleanup
      await service.close();
    });

    group('open and importDatabase', () {
      setUp(() async {
        // Create a database file
        final service = await setUpDictionaryData(inMemory: false);
        await service.close();
        // Compress database file in the expected download location
        final dbFile = File(
          path.join(
            (await path_provider.getApplicationSupportDirectory()).path,
            SagaseDictionaryConstants.dictionaryDatabaseFile,
          ),
        );
        final bytes = dbFile.readAsBytesSync();
        final archiveFile = ArchiveFile(
          SagaseDictionaryConstants.dictionaryDatabaseFile,
          bytes.length,
          bytes,
        );
        final archive = Archive();
        archive.addFile(archiveFile);
        final encodedArchive =
            ZipEncoder().encode(archive, level: DeflateLevel.bestCompression);
        File(path.join(
          (await path_provider.getApplicationCacheDirectory()).path,
          SagaseDictionaryConstants.dictionaryZip,
        )).writeAsBytesSync(encodedArchive);
        // Delete original file
        dbFile.deleteSync();
      });

      test('Initial install', () async {
        final service = DictionaryService();
        final status = await service.open();
        expect(status, DictionaryStatus.initialInstall);
        final result = await service.importDatabase(status);
        await service.close();

        expect(result, ImportResult.success);
      });

      test('Migration required', () async {
        // Create isar database
        final isar = await setUpIsar();
        // Create a my dictionary list
        await isar.writeTxn(() async {
          await isar.myDictionaryLists.put(
            isar_my_dictionary_list.MyDictionaryList()
              ..id = 0
              ..name = 'list1'
              ..timestamp = DateTime.now(),
          );
        });
        await isar.close();

        // Open and check status
        final service = DictionaryService();
        final status = await service.open();
        expect(status, DictionaryStatus.migrationRequired);

        // Do import
        final result = await service.importDatabase(status);

        // Check contents
        final dictionaryList = await service.getMyDictionaryList(0);
        expect(dictionaryList.name, 'list1');

        await service.close();

        // Check result
        expect(result, ImportResult.success);
        // Check isar database was deleted
        expect(
          File(path.join(
            (await path_provider.getApplicationSupportDirectory()).path,
            constants.isarDatabaseFile,
          )).existsSync(),
          false,
        );
      });

      test('New version available', () async {
        // Create new database and with lower dictionary version
        final oldService = await setUpDictionaryData(
          inMemory: false,
          dictionaryVersion: 1,
        );
        // Create a my dictionary list
        final dictionaryList = await oldService.createMyDictionaryList('list1');
        await oldService.close();

        // Open and check status
        final service = DictionaryService();
        final status = await service.open();
        expect(status, DictionaryStatus.outOfDate);

        // Do import
        final result = await service.importDatabase(status);

        // Check contents
        final newDictionaryList =
            await service.getMyDictionaryList(dictionaryList.id);
        expect(newDictionaryList.name, 'list1');

        await service.close();

        expect(result, ImportResult.success);
      });

      test('Previous transfer failed', () async {
        // Create new database
        final oldService = await setUpDictionaryData(inMemory: false);
        // Create a my dictionary list
        final dictionaryList = await oldService.createMyDictionaryList('list1');
        // Export user data
        final userDataPath = await oldService.exportUserData();
        // Delete my dictionary list to ensure correct transfer is happening
        await oldService.deleteMyDictionaryList(dictionaryList);
        await oldService.close();
        // Move file to expected location
        File(userDataPath!).renameSync(path.join(
          (await path_provider.getApplicationSupportDirectory()).path,
          constants.userDataTransferFile,
        ));

        // Open and check status
        final service = DictionaryService();
        final status = await service.open();
        expect(status, DictionaryStatus.transferInterrupted);

        // Do import
        final result = await service.importDatabase(status);

        // Check contents
        final newDictionaryList =
            await service.getMyDictionaryList(dictionaryList.id);
        expect(newDictionaryList.name, 'list1');

        await service.close();

        expect(result, ImportResult.success);
      });
    });
  });
}
