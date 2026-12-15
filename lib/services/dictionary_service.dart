import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/material.dart' show StringCharacters;
import 'package:flutter/services.dart';
import 'package:kana_kit/kana_kit.dart';
import 'package:path_provider/path_provider.dart' as path_provider;
import 'package:archive/archive_io.dart' as archive;
import 'package:sagase/datamodels/user_backup.dart';
import 'package:sagase/services/isar_service.dart';
import 'package:sagase/utils/constants.dart' as constants;
import 'package:sagase/utils/date_time_utils.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';
import 'package:path/path.dart' as path;

class DictionaryService {
  late AppDatabase _database;

  final _kanaKit = const KanaKit().copyWithConfig(passRomaji: true);

  DictionaryService({AppDatabase? database}) {
    if (database != null) _database = database;
  }

  Future<DictionaryStatus> open({
    bool validate = true,
    bool transferCheck = true,
  }) async {
    try {
      final appSupportDir =
          await path_provider.getApplicationSupportDirectory();

      if (transferCheck) {
        // Check if user data transfer was previously interrupted
        String userDataTransferPath = path.join(
          appSupportDir.path,
          constants.userDataTransferFile,
        );
        if (await File(userDataTransferPath).exists()) {
          return DictionaryStatus.transferInterrupted;
        }
      }

      // Check if database file exists
      String dbPath = path.join(
        appSupportDir.path,
        SagaseDictionaryConstants.dictionaryDatabaseFile,
      );

      if (!await File(dbPath).exists()) {
        if (await File(
                path.join(appSupportDir.path, constants.isarDatabaseFile))
            .exists()) {
          return DictionaryStatus.migrationRequired;
        }
        return DictionaryStatus.initialInstall;
      }

      // Open the database
      _database = AppDatabase(
        driftDatabase(
          name: SagaseDictionaryConstants.dictionaryDatabaseFile,
          native: DriftNativeOptions(
            databasePath: () async => dbPath,
          ),
        ),
      );

      if (validate) {
        return await _validateDictionary();
      } else {
        return DictionaryStatus.valid;
      }
    } catch (_) {
      return DictionaryStatus.invalid;
    }
  }

  Future<void> close() async {
    return _database.close();
  }

  Future<DictionaryStatus> _validateDictionary() async {
    // If dictionary info does not exist, something is wrong with the database
    final dictionaryInfo = await _database.dictionaryInfosDao.get();
    if (dictionaryInfo == null) {
      return DictionaryStatus.invalid;
    }

    // If database version does not match current, app update includes a new database
    if (dictionaryInfo.version != SagaseDictionaryConstants.dictionaryVersion) {
      return DictionaryStatus.outOfDate;
    }

    return DictionaryStatus.valid;
  }

  Future<List<DictionaryItem>> searchDictionary(
    String text,
    SearchFilter filter,
  ) async {
    switch (filter) {
      case SearchFilter.vocab:
        // First check if searching single kanji
        Kanji? kanji;
        if (text.characters.length == 1 &&
            text.contains(constants.kanjiRegExp)) {
          kanji = await _database.kanjisDao.getKanji(text);
        }

        // Search vocab
        final vocabList = await _database.vocabsDao.search(text);

        // Add kanji to the start of results if found
        if (kanji != null) {
          return <DictionaryItem>[kanji] + vocabList;
        } else {
          return vocabList;
        }
      case SearchFilter.kanji:
        return _database.kanjisDao.search(text);
      case SearchFilter.properNouns:
        return _database.properNounsDao.search(text);
    }
  }

  Future<Vocab> getVocab(int id, {FrontType? frontType}) async {
    return _database.vocabsDao.get(id, frontType: frontType);
  }

  Future<List<Vocab>> getVocabList(
    List<int> list, {
    FrontType? frontType,
  }) async {
    return _database.vocabsDao.getAll(list, frontType: frontType);
  }

  Future<List<Vocab>> getVocabUsingKanji(String kanji) async {
    return (await _database.vocabsDao.getUsingKanji(kanji))
      ..sort(_compareVocab);
  }

  Future<List<Vocab>> getVocabByJapaneseTextToken(
    JapaneseTextToken token,
  ) async {
    // Skip looking up numbers
    if (token.base.length == 1 &&
        token.base.codeUnitAt(0) >= '０'.codeUnitAt(0) &&
        token.base.codeUnitAt(0) <= '９'.codeUnitAt(0)) {
      return [];
    }

    final isKanaToken = _kanaKit.isKana(token.base);

    late List<Vocab> results;
    if (isKanaToken) {
      // Search by reading only
      results = await _database.vocabsDao.getByReading(token.base);
    } else {
      // Search by writing and reading
      results = await _database.vocabsDao.getByWritingAndReading(
        token.base,
        _kanaKit.toHiragana(token.baseReading),
      );
      // If nothing was found, try again with only writing
      if (results.isEmpty) {
        results = await _database.vocabsDao.getByWriting(token.base);
      }
    }

    if (results.length <= 1) return results;

    // Text often uses search-only forms of common words, such as つき合う for
    // 付き合う or 位 for くらい, so a search-only match is only dropped when it is
    // not common and a regular match ranks higher
    final searchOnlyIds = {
      for (final vocab in results)
        if (isKanaToken
            ? _matchesOnlySearchOnlyReading(vocab, token.base)
            : _matchesOnlySearchOnlyWriting(vocab, token.base))
          vocab.id,
    };
    if (searchOnlyIds.isNotEmpty && searchOnlyIds.length < results.length) {
      final bestRegularScore = results
          .where((vocab) => !searchOnlyIds.contains(vocab.id))
          .map(_getVocabScore)
          .reduce(max);
      final list = [
        for (final vocab in results)
          if (!searchOnlyIds.contains(vocab.id) ||
              vocab.common ||
              _getVocabScore(vocab) >= bestRegularScore)
            vocab,
      ];
      if (list.length == 1) return list;
      results = list;
    }

    // Check part of speech
    if (token.pos != null) {
      List<Vocab> list = List.from(results);
      outer:
      for (int i = 0; i < list.length; i++) {
        if (list[i].pos != null && list[i].pos!.contains(token.pos)) {
          continue outer;
        } else {
          for (var definition in list[i].definitions) {
            if (definition.pos != null && definition.pos!.contains(token.pos)) {
              continue outer;
            }
          }
        }
        list.removeAt(i--);
      }

      if (list.length == 1) {
        return list;
      } else if (list.isNotEmpty) {
        results = list;
      }
    }

    // If only kana, try to limit returned vocab
    if (isKanaToken) {
      // getByReading also matches readings in different kana, such as katakana
      // タブン for hiragana たぶん
      List<Vocab> list = [
        for (final vocab in results)
          if (vocab.readings.any((reading) => reading.reading == token.base))
            vocab,
      ];
      if (list.length == 1) return list;
      if (list.isEmpty) list = results;

      // Function words written in kana are usually words written only in kana,
      // such as 且つ for かつ. Other nouns, verbs and adjectives written in kana
      // are often common words usually written with kanji, such as 所 for
      // ところ, so for them the frequency score decides
      if (_kanaFunctionWordPos.contains(token.pos)) {
        final kanaList = [
          for (final vocab in list)
            if (vocab.primaryWriting == null || vocab.isUsuallyKanaAlone())
              vocab,
        ];
        if (kanaList.isNotEmpty) list = kanaList;
      }

      return list..sort(_compareVocab);
    }

    return results..sort(_compareVocab);
  }

  static const _kanaFunctionWordPos = {
    PartOfSpeech.particle,
    PartOfSpeech.auxiliary,
    PartOfSpeech.adverb,
    PartOfSpeech.conjunction,
    PartOfSpeech.interjection,
    PartOfSpeech.adjectivePn,
    PartOfSpeech.prefix,
    PartOfSpeech.pronoun,
  };

  bool _matchesOnlySearchOnlyWriting(Vocab vocab, String text) {
    final matching = [
      for (final writing in vocab.writings ?? <VocabWriting>[])
        if (writing.writing == text) writing,
    ];
    return matching.isNotEmpty &&
        matching.every((writing) => writing.isSearchOnlyForm);
  }

  // Readings are matched the same way as getByReading, but ignoring middle dots
  // because search-only forms are often a regular reading without them
  bool _matchesOnlySearchOnlyReading(Vocab vocab, String text) {
    final searchForm = _kanaKit.toHiragana(text);
    final matching = [
      for (final reading in vocab.readings)
        if (reading.reading.replaceAll('・', '') == text ||
            reading.readingSearchForm?.replaceAll('・', '') == searchForm)
          reading,
    ];
    return matching.isNotEmpty &&
        matching.every((reading) => reading.isSearchOnlyForm);
  }

  // Function to be used with list.sort
  // Compare by frequency score and commonness
  // b - a so that the list will be sorted from highest to lowest
  int _compareVocab(Vocab a, Vocab b) {
    return _getVocabScore(b) - _getVocabScore(a);
  }

  int _getVocabScore(Vocab vocab) {
    return vocab.frequencyScore + (vocab.common ? 1 : 0);
  }

  Future<Kanji?> getKanji(String kanji) async {
    return _database.kanjisDao.getKanji(kanji);
  }

  Future<List<Kanji>> getKanjiList(
    List<int> list, {
    FrontType? frontType,
  }) async {
    return _database.kanjisDao.getAll(list, frontType: frontType);
  }

  Future<List<Kanji>> getKanjiWithRadical(String radical) async {
    return _database.kanjisDao.getAllWithRadical(radical);
  }

  Future<({List<String> kanji, List<String> validComponents})>
      getKanjiWithComponents(List<String> components) async {
    return _database.kanjisDao.getAllWithComponents(components);
  }

  Future<PredefinedDictionaryList> getPredefinedDictionaryList(int id) async {
    return _database.predefinedDictionaryListsDao.get(id);
  }

  Future<List<PredefinedDictionaryList>> getPredefinedDictionaryLists(
    List<int> ids,
  ) async {
    return _database.predefinedDictionaryListsDao.getAll(ids);
  }

  Future<List<PredefinedDictionaryList>>
      getPredefinedDictionaryListsWithoutItems(List<int> ids) async {
    return _database.predefinedDictionaryListsDao.getAllWithoutItems(ids);
  }

  Future<MyDictionaryList> createMyDictionaryList(String name) async {
    return _database.myDictionaryListsDao.create(name);
  }

  Future<void> renameMyDictionaryList(
    MyDictionaryList dictionaryList,
    String name,
  ) async {
    return _database.myDictionaryListsDao.rename(dictionaryList, name);
  }

  Future<MyDictionaryList> getMyDictionaryList(int id) async {
    return _database.myDictionaryListsDao.get(id);
  }

  Future<List<MyDictionaryList>> getMyDictionaryLists(List<int> ids) async {
    return _database.myDictionaryListsDao.getAllFromList(ids);
  }

  Future<List<MyDictionaryList>> getAllMyDictionaryLists() async {
    return _database.myDictionaryListsDao.getAll();
  }

  Future<DictionaryItemIdsResult> getMyDictionaryListItems(
    MyDictionaryList dictionaryList,
  ) async {
    return _database.myDictionaryListsDao
        .getDictionaryListItems(dictionaryList);
  }

  Stream<List<MyDictionaryList>> watchMyDictionaryLists() {
    return _database.myDictionaryListsDao.watchAll();
  }

  Stream<DictionaryItemIdsResult> watchMyDictionaryListItems(
    MyDictionaryList dictionaryList,
  ) {
    return _database.myDictionaryListsDao
        .watchMyDictionaryListItems(dictionaryList);
  }

  Stream<List<int>> watchMyDictionaryListsContainingDictionaryItem(
    DictionaryItem dictionaryItem,
  ) {
    return _database.myDictionaryListsDao
        .watchContainingDictionaryItem(dictionaryItem);
  }

  Future<void> deleteMyDictionaryList(MyDictionaryList dictionaryList) async {
    return _database.myDictionaryListsDao
        .deleteMyDictionaryList(dictionaryList);
  }

  Future<void> addToMyDictionaryList(
    MyDictionaryList dictionaryList,
    DictionaryItem dictionaryItem,
  ) async {
    return _database.myDictionaryListsDao
        .addDictionaryItem(dictionaryList, dictionaryItem);
  }

  Future<void> addManyToMyDictionaryList(
    MyDictionaryList dictionaryList,
    List<DictionaryItem> dictionaryItems,
  ) async {
    await _database.myDictionaryListsDao
        .addDictionaryItems(dictionaryList, dictionaryItems);
  }

  Future<void> removeFromMyDictionaryList(
    MyDictionaryList dictionaryList,
    DictionaryItem dictionaryItem,
  ) async {
    return _database.myDictionaryListsDao
        .removeDictionaryItem(dictionaryList, dictionaryItem);
  }

  Future<List<int>> getMyDictionaryListsContainingDictionaryItem(
    DictionaryItem dictionaryItem,
  ) async {
    return _database.myDictionaryListsDao
        .getContainingDictionaryItem(dictionaryItem);
  }

  Future<MyDictionaryList?> importMyDictionaryList(String path) async {
    try {
      return await _database.myDictionaryListsDao
          .importShare(await File(path).readAsString());
    } catch (_) {
      return null;
    }
  }

  Future<FlashcardSet> createFlashcardSet(String name) async {
    return _database.flashcardSetsDao.create(name);
  }

  Future<void> updateFlashcardSet(
    FlashcardSet flashcardSet, {
    bool updateTimestamp = true,
  }) async {
    if (updateTimestamp) flashcardSet.timestamp = DateTime.now();
    return _database.flashcardSetsDao.setFlashcardSet(flashcardSet);
  }

  Future<List<FlashcardSet>> getFlashcardSets() async {
    return _database.flashcardSetsDao.getAll();
  }

  Future<void> deleteFlashcardSet(FlashcardSet flashcardSet) async {
    return _database.flashcardSetsDao.deleteFlashcardSet(flashcardSet);
  }

  Future<List<DictionaryItem>> getFlashcardSetFlashcards(
    FlashcardSet flashcardSet,
  ) async {
    Set<int> vocabIds = {};
    Set<int> kanjiIds = {};
    Set<int> grammarIds = {};
    // Get predefined dictionary list vocab/kanji/grammar ids
    final predefinedDictionaryLists = await getPredefinedDictionaryLists(
        flashcardSet.predefinedDictionaryLists);
    for (var dictionaryList in predefinedDictionaryLists) {
      vocabIds.addAll(dictionaryList.vocab);
      kanjiIds.addAll(dictionaryList.kanji);
      grammarIds.addAll(dictionaryList.grammar);
    }

    // Get my dictionary list vocab/kanji/grammar ids
    final myDictionaryLists =
        await getMyDictionaryLists(flashcardSet.myDictionaryLists);
    for (var dictionaryList in myDictionaryLists) {
      final items = await _database.myDictionaryListsDao
          .getDictionaryListItems(dictionaryList);
      vocabIds.addAll(items.vocabIds);
      kanjiIds.addAll(items.kanjiIds);
      grammarIds.addAll(items.grammarIds);
    }

    // Load vocab, kanji, and grammar
    return (await getVocabList(
          vocabIds.toList(),
          frontType: flashcardSet.frontType,
        ))
            .cast<DictionaryItem>() +
        await getKanjiList(
          kanjiIds.toList(),
          frontType: flashcardSet.frontType,
        ) +
        await getGrammarList(
          grammarIds.toList(),
          frontType: flashcardSet.frontType,
        );
  }

  Future<bool> resetFlashcardSetSpacedRepetitionData(
    FlashcardSet flashcardSet,
  ) async {
    final previousStreak = flashcardSet.streak;
    final previousTimestamp = flashcardSet.timestamp;

    try {
      await _database.transaction(() async {
        // Get dictionary items for the flashcard set
        final dictionaryItems = await getFlashcardSetFlashcards(flashcardSet);

        // Delete the appropriate spaced repetition data
        for (var item in dictionaryItems) {
          if (item.spacedRepetitionData == null) continue;
          await _database.spacedRepetitionDatasDao
              .deleteSpacedRepetitionData(item, flashcardSet.frontType);
        }

        // Delete flashcard set reports
        await _database.flashcardSetsDao
            .deleteFlashcardSetReports(flashcardSet);

        flashcardSet.streak = 0;
        await updateFlashcardSet(flashcardSet);
      });

      return true;
    } catch (_) {
      // Database changes were rolled back so also restore the flashcard set
      flashcardSet.streak = previousStreak;
      flashcardSet.timestamp = previousTimestamp;
      return false;
    }
  }

  Future<FlashcardSetReport> createFlashcardSetReport(
    FlashcardSet flashcardSet,
    int date,
  ) async {
    return _database.flashcardSetsDao
        .createFlashcardSetReport(flashcardSet, date);
  }

  Future<void> setFlashcardSetReport(
    FlashcardSetReport flashcardSetReport,
  ) async {
    return _database.flashcardSetsDao.setFlashcardSetReport(flashcardSetReport);
  }

  Future<FlashcardSetReport?> getFlashcardSetReport(
    FlashcardSet flashcardSet,
    int date,
  ) async {
    return _database.flashcardSetsDao.getFlashcardSetReport(flashcardSet, date);
  }

  Future<FlashcardSetReport?> getRecentFlashcardSetReport(
    FlashcardSet flashcardSet,
  ) async {
    return _database.flashcardSetsDao.getRecentFlashcardSetReport(flashcardSet);
  }

  Future<List<FlashcardSetReport>> getFlashcardSetReportRange(
    FlashcardSet flashcardSet,
    int startDate,
    int endDate,
  ) async {
    return _database.flashcardSetsDao.getFlashcardSetReportRange(
      flashcardSet,
      startDate,
      endDate,
    );
  }

  Future<void> spaceOutFlashcards(List<DictionaryItem> flashcards) async {
    const flashcardsToKeep = 150;
    const days = 13;

    final flashcardsToSpaceOut = flashcards.length - flashcardsToKeep;
    if (flashcardsToSpaceOut <= 0) return;

    await _database.transaction(() async {
      final now = DateTime.now();

      for (int i = 0; i < days; i++) {
        final flashcardsForDay = flashcardsToSpaceOut ~/ days +
            (i < flashcardsToSpaceOut % days ? 1 : 0);
        // DateTime handles rollover for days going past the real month
        final dueDate = DateTime(now.year, now.month, now.day + i + 1).toInt();
        for (int j = 0; j < flashcardsForDay; j++) {
          await setSpacedRepetitionData(
            flashcards
                .removeLast()
                .spacedRepetitionData!
                .copyWith(dueDate: dueDate),
          );
        }
      }
    });
  }

  Future<void> setSpacedRepetitionData(SpacedRepetitionData data) async {
    return _database.spacedRepetitionDatasDao.set(data);
  }

  Future<void> deleteSpacedRepetitionData(
    DictionaryItem dictionaryItem,
    FrontType frontType,
  ) async {
    return _database.spacedRepetitionDatasDao
        .deleteSpacedRepetitionData(dictionaryItem, frontType);
  }

  Future<Radical> getRadical(String radical) async {
    return _database.radicalsDao.get(radical);
  }

  Future<List<Radical>> getAllRadicals() async {
    return _database.radicalsDao.getAll();
  }

  Future<List<Radical>> getClassicRadicals() async {
    return _database.radicalsDao.getClassic();
  }

  Future<List<Radical>> getImportantRadicals() async {
    return _database.radicalsDao.getImportant();
  }

  Future<List<SearchHistoryItem>> getSearchHistory() async {
    return _database.searchHistoryItemsDao.getAll();
  }

  Future<void> setSearchHistoryItem(SearchHistoryItem item) async {
    return _database.searchHistoryItemsDao.set(item);
  }

  Future<void> deleteSearchHistoryItem(SearchHistoryItem item) async {
    return _database.searchHistoryItemsDao.deleteItem(item);
  }

  Future<void> deleteSearchHistory() async {
    await _database.searchHistoryItemsDao.deleteAll();
    await _database.textAnalysisHistoryItemsDao.deleteAll();
  }

  Future<List<TextAnalysisHistoryItem>> getTextAnalysisHistory() async {
    return _database.textAnalysisHistoryItemsDao.getAll();
  }

  Future<TextAnalysisHistoryItem> createTextAnalysisHistoryItem(
      String text) async {
    return _database.textAnalysisHistoryItemsDao.create(text);
  }

  Future<void> setTextAnalysisHistoryItem(TextAnalysisHistoryItem item) async {
    return _database.textAnalysisHistoryItemsDao.set(item);
  }

  Future<void> deleteTextAnalysisHistoryItem(
    TextAnalysisHistoryItem item,
  ) async {
    return _database.textAnalysisHistoryItemsDao.deleteItem(item);
  }

  Future<List<ProperNoun>> getProperNounByJapaneseTextToken(
    JapaneseTextToken token,
  ) async {
    if (_kanaKit.isKana(token.base)) {
      return _database.properNounsDao.getByReading(token.base);
    } else {
      final results = await _database.properNounsDao.getByWritingAndReading(
        token.base,
        _kanaKit.toHiragana(token.baseReading),
      );
      // If nothing was found, try again with only writing
      if (results.isEmpty) {
        return _database.properNounsDao.getByWriting(token.base);
      } else {
        return results;
      }
    }
  }

  Future<void> setVocabNote(int vocabId, String note) async {
    await _database.vocabsDao.setNote(vocabId, note);
  }

  Future<void> deleteVocabNote(int vocabId) async {
    await _database.vocabsDao.deleteNote(vocabId);
  }

  Future<void> setKanjiNote(int kanjiId, String note) async {
    await _database.kanjisDao.setNote(kanjiId, note);
  }

  Future<void> deleteKanjiNote(int kanjiId) async {
    await _database.kanjisDao.deleteNote(kanjiId);
  }

  Future<Grammar> getGrammar(int id) async {
    return _database.grammarsDao.get(id);
  }

  Future<List<Grammar>> getGrammarList(
    List<int> list, {
    FrontType? frontType,
  }) async {
    return _database.grammarsDao.getAll(list, frontType: frontType);
  }

  Future<bool> restoreFromBackup(String backupFilePath) async {
    try {
      final file = File(backupFilePath);
      if (!await file.exists()) return false;
      final userBackup = UserBackup.fromBackupJson(await file.readAsString());
      if (userBackup == null) return false;

      await _database.transaction(() async {
        // Delete existing user data
        await _database.flashcardSetsDao.deleteAll();
        await _database.myDictionaryListsDao.deleteAll();
        await _database.spacedRepetitionDatasDao.deleteAll();
        await deleteSearchHistory();
        await _database.vocabsDao.deleteAllNotes();
        await _database.kanjisDao.deleteAllNotes();

        // Import user data from backup
        if (!await _importUserBackup(userBackup)) {
          throw Exception('Import failed');
        }
      });

      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> exportUserData() async {
    try {
      // My dictionary lists
      List<String> myDictionaryListBackups = [];
      final dictionaryLists = await getAllMyDictionaryLists();
      for (final dictionaryList in dictionaryLists) {
        final result = await getMyDictionaryListItems(dictionaryList);
        myDictionaryListBackups.add(
          dictionaryList
              .copyWith(
                  vocab: result.vocabIds,
                  kanji: result.kanjiIds,
                  grammar: result.grammarIds)
              .toBackupJson(),
        );
      }

      // Flashcard sets
      List<String> flashcardSetBackups = [];
      final flashcardSets = await getFlashcardSets();
      for (final flashcardSet in flashcardSets) {
        flashcardSetBackups.add(flashcardSet.toBackupJson());
      }

      // Flashcard set reports
      List<String> flashcardSetReportBackups = [];
      final flashcardSetReports =
          await _database.flashcardSetsDao.getAllFlashcardSetReports();
      for (final flashcardSetReport in flashcardSetReports) {
        flashcardSetReportBackups.add(flashcardSetReport.toBackupJson());
      }

      // Spaced repetition data
      List<String> spacedRepetitionDataBackups = [];
      final spacedRepetitionDataList =
          await _database.spacedRepetitionDatasDao.getAll();
      for (final spacedRepetitionData in spacedRepetitionDataList) {
        spacedRepetitionDataBackups.add(
          spacedRepetitionData.toBackupJson(),
        );
      }

      // Search history
      final List<String> searchHistoryBackups = [];
      final searchHistoryItems = await getSearchHistory();
      for (final item in searchHistoryItems) {
        searchHistoryBackups.add(item.searchText);
      }

      // Text analysis history
      final List<String> textAnalysisHistoryBackups = [];
      final textAnalysisHistoryItems = await getTextAnalysisHistory();
      for (final item in textAnalysisHistoryItems) {
        textAnalysisHistoryBackups.add(item.analysisText);
      }

      // Vocab notes
      final List<String> vocabNoteBackups = [];
      final vocabNotes = await _database.vocabsDao.getAllNotes();
      for (final note in vocabNotes) {
        vocabNoteBackups.add(note.toBackupJson());
      }

      // Kanji notes
      final List<String> kanjiNoteBackups = [];
      final kanjiNotes = await _database.kanjisDao.getAllNotes();
      for (final note in kanjiNotes) {
        kanjiNoteBackups.add(note.toBackupJson());
      }

      // Create instance
      DateTime now = DateTime.now();
      final backup = UserBackup(
        dictionaryVersion: SagaseDictionaryConstants.dictionaryVersion,
        timestamp: now,
        myDictionaryLists: myDictionaryListBackups,
        flashcardSets: flashcardSetBackups,
        flashcardSetReports: flashcardSetReportBackups,
        spacedRepetitionData: spacedRepetitionDataBackups,
        searchHistory: searchHistoryBackups,
        textAnalysisHistory: textAnalysisHistoryBackups,
        vocabNotes: vocabNoteBackups,
        kanjiNotes: kanjiNoteBackups,
      );

      // Create file and write to it
      final file = File(path.join(
        (await path_provider.getApplicationCacheDirectory()).path,
        'backup_${now.year}-${now.month}-${now.day}_${now.millisecondsSinceEpoch}.sagase',
      ));

      await file.writeAsString(backup.toBackupJson());

      return file.path;
    } catch (_) {
      return null;
    }
  }

  Future<bool> importUserData(String path) async {
    try {
      // Check if file exists in provided path
      final file = File(path);
      if (!await file.exists()) return false;

      // Try to decode the backup file
      final userBackup = UserBackup.fromBackupJson(await file.readAsString());
      if (userBackup == null) return false;

      return await _importUserBackup(userBackup);
    } catch (_) {
      return false;
    }
  }

  Future<bool> _importUserBackup(UserBackup userBackup) async {
    try {
      await _database.transaction(() async {
        // My dictionary lists
        for (final json in userBackup.myDictionaryLists) {
          await _database.myDictionaryListsDao.importBackup(json);
        }

        // Flashcard sets
        for (final flashcardSetJson in userBackup.flashcardSets) {
          await _database.flashcardSetsDao.importBackup(flashcardSetJson);
        }

        // Flashcard set reports
        for (final flashcardSetReportJson in userBackup.flashcardSetReports) {
          await _database.flashcardSetsDao.setFlashcardSetReport(
              FlashcardSetReport.fromBackupJson(flashcardSetReportJson));
        }

        // Spaced repetition data
        for (final spacedRepetitionDataJson
            in userBackup.spacedRepetitionData) {
          await _database.spacedRepetitionDatasDao.set(
            SpacedRepetitionData.fromBackupJson(
                jsonDecode(spacedRepetitionDataJson)),
          );
        }

        // Old vocab spaced repetition data format
        for (final entry in userBackup.vocabSpacedRepetitionData.entries) {
          final spacedRepetitionData = SpacedRepetitionData.fromBackupJsonOld(
            jsonDecode(entry.value),
            int.parse(entry.key),
            DictionaryItemType.vocab,
            FrontType.japanese,
          );

          await _database.spacedRepetitionDatasDao.set(spacedRepetitionData);
        }

        // Old vocab spaced repetition data English format
        for (var entry in userBackup.vocabSpacedRepetitionDataEnglish.entries) {
          final spacedRepetitionData = SpacedRepetitionData.fromBackupJsonOld(
            jsonDecode(entry.value),
            int.parse(entry.key),
            DictionaryItemType.vocab,
            FrontType.english,
          );

          await _database.spacedRepetitionDatasDao.set(spacedRepetitionData);
        }

        // Old Kanji spaced repetition data format
        for (final entry in userBackup.kanjiSpacedRepetitionData.entries) {
          final spacedRepetitionData = SpacedRepetitionData.fromBackupJsonOld(
            jsonDecode(entry.value),
            int.parse(entry.key),
            DictionaryItemType.kanji,
            FrontType.japanese,
          );

          await _database.spacedRepetitionDatasDao.set(spacedRepetitionData);
        }

        // Old Kanji spaced repetition data English format
        for (var entry in userBackup.kanjiSpacedRepetitionDataEnglish.entries) {
          final spacedRepetitionData = SpacedRepetitionData.fromBackupJsonOld(
            jsonDecode(entry.value),
            int.parse(entry.key),
            DictionaryItemType.kanji,
            FrontType.english,
          );

          await _database.spacedRepetitionDatasDao.set(spacedRepetitionData);
        }

        // Search history
        for (int i = 0; i < userBackup.searchHistory.length; i++) {
          await setSearchHistoryItem(
            SearchHistoryItem(
              id: userBackup.searchHistory.length - i,
              searchText: userBackup.searchHistory[i],
            ),
          );
        }

        // Text analysis history
        for (int i = 0; i < userBackup.textAnalysisHistory.length; i++) {
          await setTextAnalysisHistoryItem(
            TextAnalysisHistoryItem(
              id: userBackup.textAnalysisHistory.length - i,
              analysisText: userBackup.textAnalysisHistory[i],
            ),
          );
        }

        // Vocab notes
        for (final vocabNoteJson in userBackup.vocabNotes) {
          final vocabNote = VocabNote.fromBackupJson(jsonDecode(vocabNoteJson));
          await setVocabNote(vocabNote.id, vocabNote.note);
        }

        // Kanji notes
        for (final kanjiNoteJson in userBackup.kanjiNotes) {
          final kanjiNote = KanjiNote.fromBackupJson(jsonDecode(kanjiNoteJson));
          await setKanjiNote(kanjiNote.id, kanjiNote.note);
        }
      });

      return true;
    } catch (_) {
      return false;
    }
  }

  Future<ImportResult> importDatabase(DictionaryStatus status) async {
    try {
      final appSupportDir =
          await path_provider.getApplicationSupportDirectory();
      final appCacheDir = await path_provider.getApplicationCacheDirectory();

      // If upgrading from isar to sql export user data to file
      final isarDb =
          File(path.join(appSupportDir.path, constants.isarDatabaseFile));
      if (await isarDb.exists()) {
        final isarService = IsarService();
        await isarService.initialize();

        // Export user data and move it to support directory
        final isarUserDataPath = await isarService.exportUserData();
        await isarService.close();

        if (isarUserDataPath == null) return ImportResult.transferFailed;

        await File(isarUserDataPath).rename(
            path.join(appSupportDir.path, constants.userDataTransferFile));

        // Delete isar database file
        await isarDb.delete();
        final newDbLockFile =
            File(path.join(appSupportDir.path, constants.isarDatabaseLockFile));
        if (await newDbLockFile.exists()) await newDbLockFile.delete();
      }

      // If upgrading from older database export user data to file
      if (status == DictionaryStatus.outOfDate) {
        final userDataPath = await exportUserData();
        if (userDataPath == null) return ImportResult.transferFailed;

        await File(userDataPath).rename(
            path.join(appSupportDir.path, constants.userDataTransferFile));

        // Remove old database file
        await close();
        final oldDbFile = File(path.join(
          appSupportDir.path,
          SagaseDictionaryConstants.dictionaryDatabaseFile,
        ));
        if (await oldDbFile.exists()) await oldDbFile.delete();
      }

      // Start isolate to handle zip file extraction
      final rootIsolateToken = RootIsolateToken.instance!;
      await Isolate.run(() async {
        BackgroundIsolateBinaryMessenger.ensureInitialized(rootIsolateToken);
        // Extract zip to application support directory
        final zipFile = File(path.join(
          appCacheDir.path,
          SagaseDictionaryConstants.dictionaryZip,
        ));
        await archive.extractFileToDisk(zipFile.path, appSupportDir.path);

        // Delete zip file
        await zipFile.delete();
      });

      // Open dictionary and return failed import if not valid
      final newDictionaryStatus = await open(transferCheck: false);
      if (newDictionaryStatus != DictionaryStatus.valid) {
        return ImportResult.failed;
      }

      // Transfer user data if it exists
      // This also catches previously failed transfers
      final userDataTransfer =
          File(path.join(appSupportDir.path, constants.userDataTransferFile));
      if (await userDataTransfer.exists()) {
        final importResult = await importUserData(userDataTransfer.path);
        if (!importResult) return ImportResult.failed;
        await userDataTransfer.delete();
      }

      return ImportResult.success;
    } catch (_) {
      return ImportResult.failed;
    }
  }

  Future<bool> importProperNouns() async {
    try {
      final appCacheDir = await path_provider.getApplicationCacheDirectory();

      // Start isolate to handle zip file extraction
      final rootIsolateToken = RootIsolateToken.instance!;
      await Isolate.run(() async {
        BackgroundIsolateBinaryMessenger.ensureInitialized(rootIsolateToken);
        // Extract zip to application support directory
        final zipFile = File(path.join(
          appCacheDir.path,
          SagaseDictionaryConstants.properNounDictionaryZip,
        ));
        await archive.extractFileToDisk(zipFile.path, appCacheDir.path);

        // Delete zip file
        await zipFile.delete();
      });

      final properNounDictionaryFile = File(path.join(
        appCacheDir.path,
        SagaseDictionaryConstants.properNounDictionaryDatabaseFile,
      ));

      await _database.properNounsDao
          .importProperNouns(properNounDictionaryFile.path);

      await properNounDictionaryFile.delete();

      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> clearProperNouns() async {
    await _database.properNounsDao.deleteProperNouns();
  }
}

enum DictionaryStatus {
  valid,
  invalid,
  outOfDate,
  initialInstall,
  migrationRequired,
  transferInterrupted,
}

enum SearchFilter {
  vocab,
  kanji,
  properNouns,
}

enum ImportResult {
  success,
  failed,
  transferFailed,
}
