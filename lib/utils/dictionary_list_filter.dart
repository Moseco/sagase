import 'package:kana_kit/kana_kit.dart';
import 'package:sagase/utils/furigana_utils.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';

const _kanaKit = KanaKit();

/// Marks in grammar forms that do not have to be typed, such as in `〜（ら）れる`.
final _grammarMarksRegExp = RegExp(r'[〜～~（）()]');

/// Best effort search of items that are already loaded. Relies on the romaji
/// and search forms stored in the dictionary, which the main search also uses.
class DictionaryListFilter {
  const DictionaryListFilter();

  List<Vocab> filterVocab(List<Vocab> vocabList, String query) {
    return _filter(vocabList, query, (query, vocab) {
      if (query.isRomaji) {
        return vocab.readings.any((reading) => query.matchesRomaji(
                reading.readingRomaji, reading.readingRomajiSimplified)) ||
            query.matchesEnglish(vocab.definitions.map((e) => e.definition));
      }
      return vocab.readings.any((reading) => query.matchesJapanese(
              reading.reading, reading.readingSearchForm)) ||
          (vocab.writings ?? []).any((writing) => query.matchesJapanese(
              writing.writing, writing.writingSearchForm));
    });
  }

  List<Kanji> filterKanji(List<Kanji> kanjiList, String query) {
    return _filter(kanjiList, query, (query, kanji) {
      final readings = [
        ...?kanji.onReadings,
        ...?kanji.kunReadings,
        ...?kanji.nanori,
      ];
      if (query.isRomaji) {
        return readings.any((reading) => query.matchesRomaji(
                reading.readingRomaji, reading.readingRomajiSimplified)) ||
            query.matchesEnglish([kanji.meaning ?? '']);
      }
      // A kanji matches if it is written in the query (食べる finds 食)
      return query.text.contains(kanji.kanji) ||
          readings.any((reading) => query.matchesJapanese(
              reading.reading, reading.readingSearchForm));
    });
  }

  List<Grammar> filterGrammar(List<Grammar> grammarList, String query) {
    String clean(String text) =>
        text.replaceAll(_grammarMarksRegExp, '').replaceAll(' ', '');

    return _filter(
      grammarList,
      query.replaceAll(_grammarMarksRegExp, ''),
      (query, grammar) {
        final reading = clean(furiganaToReading(grammar.form));
        if (query.isRomaji) {
          return _kanaKit.toRomaji(reading).contains(clean(query.text)) ||
              query.matchesEnglish([grammar.meaning]);
        }
        return reading.contains(clean(query.hiragana)) ||
            clean(removeFurigana(grammar.form)).contains(clean(query.text));
      },
    );
  }

  /// Finds vocab from the base forms of parsed text, so that 食べた finds 食べる.
  /// Only exact matches are included since the text can be split into very short
  /// words. Particles and auxiliaries are skipped because they would be found as
  /// unrelated words, such as 歯 for は.
  List<Vocab> filterVocabByTokens(
    List<Vocab> vocabList,
    List<JapaneseTextToken> tokens,
  ) {
    return {
      for (final token in tokens)
        if (token.pos != PartOfSpeech.particle &&
            token.pos != PartOfSpeech.auxiliary)
          ...vocabList.where((vocab) =>
              vocab.readings.any((e) => e.reading == token.base) ||
              (vocab.writings ?? []).any((e) => e.writing == token.base)),
    }.toList();
  }

  static List<T> _filter<T>(
    List<T> list,
    String query,
    bool Function(_Query query, T item) matches,
  ) {
    final text = query
        .romajiToHalfWidth()
        .replaceAll('\u3000', ' ') // Space typed by Japanese keyboards
        .toLowerCase()
        .removeDiacritics()
        .trim();
    if (text.isEmpty) return list;

    final parsedQuery = _Query(text);
    return list.where((item) => matches(parsedQuery, item)).toList();
  }
}

class _Query {
  final String text;
  final String romaji;
  final bool isRomaji;
  final String hiragana;
  final List<RegExp> _wordRegExps;

  _Query(this.text)
      // Not for English, which has words like "don't" and "e-mail"
      : romaji = text.normalizeRomaji(),
        isRomaji = _kanaKit.isRomaji(text),
        // Converted through katakana so that ー becomes a vowel like it does in
        // the search forms, even when typed as hiragana (ばたー)
        hiragana = _kanaKit.toHiragana(_kanaKit.toKatakana(text)),
        _wordRegExps = [
          for (final word in text.splitWords())
            RegExp(r'\b' + RegExp.escape(word), caseSensitive: false),
        ];

  bool matchesRomaji(String reading, String? simplified) =>
      reading.startsWith(romaji) || (simplified?.startsWith(romaji) ?? false);

  bool matchesJapanese(String japanese, String? searchForm) =>
      japanese.contains(text) || (searchForm ?? japanese).contains(hiragana);

  /// Every word of the query has to be the start of a word in the text.
  bool matchesEnglish(Iterable<String> texts) =>
      _wordRegExps.isNotEmpty &&
      _wordRegExps.every((word) => texts.any(word.hasMatch));
}
