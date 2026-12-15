import 'package:flutter_test/flutter_test.dart';
import 'package:mecab_dart/mecab_dart.dart';
import 'package:sagase/services/mecab_service.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';

void main() {
  group('MecabServiceTest', () {
    final service = MecabService();

    test('createRubyTextPairs', () {
      var pairs = service.createRubyTextPairs('周り', 'まわり');
      expect(pairs.length, 2);
      expect(pairs[0].writing, '周');
      expect(pairs[0].reading, 'まわ');
      expect(pairs[1].writing, 'り');

      pairs = service.createRubyTextPairs('川', 'かわ');
      expect(pairs.length, 1);
      expect(pairs[0].writing, '川');
      expect(pairs[0].reading, 'かわ');

      pairs = service.createRubyTextPairs('ありがとう', 'ありがとう');
      expect(pairs.length, 1);
      expect(pairs[0].writing, 'ありがとう');

      pairs = service.createRubyTextPairs('コーヒー', 'コーヒー');
      expect(pairs.length, 1);
      expect(pairs[0].writing, 'コーヒー');

      pairs = service.createRubyTextPairs('仕返し', 'しかえし');
      expect(pairs.length, 2);
      expect(pairs[0].writing, '仕返');
      expect(pairs[0].reading, 'しかえ');
      expect(pairs[1].writing, 'し');

      pairs = service.createRubyTextPairs('我々', 'われわれ');
      expect(pairs.length, 1);
      expect(pairs[0].writing, '我々');
      expect(pairs[0].reading, 'われわれ');

      pairs = service.createRubyTextPairs('我われ', 'われわれ');
      expect(pairs.length, 2);
      expect(pairs[0].writing, '我');
      expect(pairs[0].reading, 'われ');
      expect(pairs[1].writing, 'われ');

      pairs = service.createRubyTextPairs('ジェット機', 'ジェットき');
      expect(pairs.length, 2);
      expect(pairs[0].writing, 'ジェット');
      expect(pairs[1].writing, '機');
      expect(pairs[1].reading, 'き');

      pairs = service.createRubyTextPairs('買い物', 'かいもの');
      expect(pairs.length, 3);
      expect(pairs[0].writing, '買');
      expect(pairs[0].reading, 'か');
      expect(pairs[1].writing, 'い');
      expect(pairs[2].writing, '物');
      expect(pairs[2].reading, 'もの');

      pairs = service.createRubyTextPairs('お金', 'おかね');
      expect(pairs.length, 2);
      expect(pairs[0].writing, 'お');
      expect(pairs[1].writing, '金');
      expect(pairs[1].reading, 'かね');

      pairs = service.createRubyTextPairs('お父さん', 'おとうさん');
      expect(pairs.length, 3);
      expect(pairs[0].writing, 'お');
      expect(pairs[1].writing, '父');
      expect(pairs[1].reading, 'とう');
      expect(pairs[2].writing, 'さん');

      pairs = service.createRubyTextPairs('立ち上がる', 'たちあがる');
      expect(pairs.length, 4);
      expect(pairs[0].writing, '立');
      expect(pairs[0].reading, 'た');
      expect(pairs[1].writing, 'ち');
      expect(pairs[2].writing, '上');
      expect(pairs[2].reading, 'あ');
      expect(pairs[3].writing, 'がる');

      pairs = service.createRubyTextPairs('ドン引き', 'どんびき');
      expect(pairs.length, 3);
      expect(pairs[0].writing, 'ドン');
      expect(pairs[1].writing, '引');
      expect(pairs[1].reading, 'び');
      expect(pairs[2].writing, 'き');

      pairs = service.createRubyTextPairs('ＰＡＳＭＯ', 'ぱすも');
      expect(pairs.length, 1);
      expect(pairs[0].writing, 'ＰＡＳＭＯ');
      expect(pairs[0].reading, 'パスモ');

      pairs = service.createRubyTextPairs('ＩＣカード', 'あいしいかあど');
      expect(pairs.length, 2);
      expect(pairs[0].writing, 'ＩＣ');
      expect(pairs[0].reading, 'アイシイ');
      expect(pairs[1].writing, 'カード');

      pairs = service.createRubyTextPairs('近所付き合い', 'きんじょづきあい');
      expect(pairs.length, 4);
      expect(pairs[0].writing, '近所付');
      expect(pairs[0].reading, 'きんじょづ');
      expect(pairs[1].writing, 'き');
      expect(pairs[2].writing, '合');
      expect(pairs[2].reading, 'あ');
      expect(pairs[3].writing, 'い');
    });

    test('createRubyTextPairs katakana reading', () {
      var pairs = service.createRubyTextPairs('周り', 'マワリ');
      expect(pairs.length, 2);
      expect(pairs[0].writing, '周');
      expect(pairs[0].reading, 'まわ');
      expect(pairs[1].writing, 'り');

      pairs = service.createRubyTextPairs('川', 'カワ');
      expect(pairs.length, 1);
      expect(pairs[0].writing, '川');
      expect(pairs[0].reading, 'かわ');

      pairs = service.createRubyTextPairs('ありがとう', 'アリガトウ');
      expect(pairs.length, 1);
      expect(pairs[0].writing, 'ありがとう');

      pairs = service.createRubyTextPairs('コーヒー', 'コーヒー');
      expect(pairs.length, 1);
      expect(pairs[0].writing, 'コーヒー');

      pairs = service.createRubyTextPairs('仕返し', 'シカエシ');
      expect(pairs.length, 2);
      expect(pairs[0].writing, '仕返');
      expect(pairs[0].reading, 'しかえ');
      expect(pairs[1].writing, 'し');

      pairs = service.createRubyTextPairs('我々', 'ワレワレ');
      expect(pairs.length, 1);
      expect(pairs[0].writing, '我々');
      expect(pairs[0].reading, 'われわれ');

      pairs = service.createRubyTextPairs('我われ', 'ワレワレ');
      expect(pairs.length, 2);
      expect(pairs[0].writing, '我');
      expect(pairs[0].reading, 'われ');
      expect(pairs[1].writing, 'われ');

      pairs = service.createRubyTextPairs('ジェット機', 'ジェットキ');
      expect(pairs.length, 2);
      expect(pairs[0].writing, 'ジェット');
      expect(pairs[1].writing, '機');
      expect(pairs[1].reading, 'き');

      pairs = service.createRubyTextPairs('買い物', 'カイモノ');
      expect(pairs.length, 3);
      expect(pairs[0].writing, '買');
      expect(pairs[0].reading, 'か');
      expect(pairs[1].writing, 'い');
      expect(pairs[2].writing, '物');
      expect(pairs[2].reading, 'もの');

      pairs = service.createRubyTextPairs('お金', 'オカネ');
      expect(pairs.length, 2);
      expect(pairs[0].writing, 'お');
      expect(pairs[1].writing, '金');
      expect(pairs[1].reading, 'かね');

      pairs = service.createRubyTextPairs('お父さん', 'オトウサン');
      expect(pairs.length, 3);
      expect(pairs[0].writing, 'お');
      expect(pairs[1].writing, '父');
      expect(pairs[1].reading, 'とう');
      expect(pairs[2].writing, 'さん');

      pairs = service.createRubyTextPairs('立ち上がる', 'タチアガル');
      expect(pairs.length, 4);
      expect(pairs[0].writing, '立');
      expect(pairs[0].reading, 'た');
      expect(pairs[1].writing, 'ち');
      expect(pairs[2].writing, '上');
      expect(pairs[2].reading, 'あ');
      expect(pairs[3].writing, 'がる');

      pairs = service.createRubyTextPairs('ドン引き', 'ドンビキ');
      expect(pairs.length, 3);
      expect(pairs[0].writing, 'ドン');
      expect(pairs[1].writing, '引');
      expect(pairs[1].reading, 'び');
      expect(pairs[2].writing, 'き');

      pairs = service.createRubyTextPairs('ＰＡＳＭＯ', 'パスモ');
      expect(pairs.length, 1);
      expect(pairs[0].writing, 'ＰＡＳＭＯ');
      expect(pairs[0].reading, 'パスモ');

      pairs = service.createRubyTextPairs('ＩＣカード', 'アイシーカード');
      expect(pairs.length, 2);
      expect(pairs[0].writing, 'ＩＣ');
      expect(pairs[0].reading, 'アイシイ');
      expect(pairs[1].writing, 'カード');
    });

    test('createRubyTextPairs mismatched writing and reading', () {
      var pairs = service.createRubyTextPairs('周り', 'まわた');
      expect(pairs.length, 1);
      expect(pairs[0].writing, '周り');
      expect(pairs[0].reading, 'まわた');
      pairs = service.createRubyTextPairs('周り', 'マワタ');
      expect(pairs.length, 1);
      expect(pairs[0].writing, '周り');
      expect(pairs[0].reading, 'まわた');

      pairs = service.createRubyTextPairs('周り', 'まわりた');
      expect(pairs.length, 1);
      expect(pairs[0].writing, '周り');
      expect(pairs[0].reading, 'まわりた');
      pairs = service.createRubyTextPairs('周り', 'マワリタ');
      expect(pairs.length, 1);
      expect(pairs[0].writing, '周り');
      expect(pairs[0].reading, 'まわりた');

      pairs = service.createRubyTextPairs('周りた', 'まわり');
      expect(pairs.length, 1);
      expect(pairs[0].writing, '周りた');
      expect(pairs[0].reading, 'まわり');
      pairs = service.createRubyTextPairs('周りた', 'マワリ');
      expect(pairs.length, 1);
      expect(pairs[0].writing, '周りた');
      expect(pairs[0].reading, 'まわり');
    });

    group('groupTokens', () {
      // Tokens as given by mecab with ipadic, shown as the text of each grouped
      // token with the text of its trailing tokens after a +
      List<String> groupTokens(List<String> tokens) => [
            for (final token
                in service.groupTokens(tokens.map(TokenNode.new).toList()))
              [
                token.original,
                ...?token.trailing?.map((trailing) => trailing.original),
              ].join('+'),
          ];

      test('Endings are attached to the nominalizer の', () {
        expect(
          groupTokens([
            '赤い\t形容詞,自立,*,*,形容詞・アウオ段,基本形,赤い,アカイ,アカイ',
            'の\t名詞,非自立,一般,*,*,*,の,ノ,ノ',
            'な\t助動詞,*,*,*,特殊・ダ,体言接続,だ,ナ,ナ',
            'ん\t名詞,非自立,一般,*,*,*,ん,ン,ン',
            'です\t助動詞,*,*,*,特殊・デス,基本形,です,デス,デス',
            '。\t記号,句点,*,*,*,*,。,。,。',
            'EOS',
          ]),
          ['赤い', 'の+な+ん', 'です', '。'],
        );
      });

      test('Endings are not attached to particles', () {
        expect(
          groupTokens([
            'これ\t名詞,代名詞,一般,*,*,*,これ,コレ,コレ',
            'だけ\t助詞,副助詞,*,*,*,*,だけ,ダケ,ダケ',
            'な\t助動詞,*,*,*,特殊・ダ,体言接続,だ,ナ,ナ',
            'ん\t名詞,非自立,一般,*,*,*,ん,ン,ン',
            'です\t助動詞,*,*,*,特殊・デス,基本形,です,デス,デス',
            'EOS',
          ]),
          ['これ', 'だけ', 'な+ん', 'です'],
        );
      });

      test('Endings are attached to conjugated words', () {
        expect(
          groupTokens([
            '買っ\t動詞,自立,*,*,五段・ワ行促音便,連用タ接続,買う,カッ,カッ',
            'た\t助動詞,*,*,*,特殊・タ,基本形,た,タ,タ',
            'EOS',
          ]),
          ['買っ+た'],
        );
      });
    });

    group('getBaseReading', () {
      // Surface and features as given by mecab with ipadic
      String getBaseReading(String surface, String features) =>
          service.getBaseReading(surface, features.split(','));

      test('Conjugated verbs', () {
        expect(
          getBaseReading('入り', '動詞,自立,*,*,五段・ラ行,連用形,入る,ハイリ,ハイリ'),
          'ハイル',
        );
        expect(
          getBaseReading('行っ', '動詞,自立,*,*,五段・カ行促音便,連用タ接続,行く,イッ,イッ'),
          'イク',
        );
        expect(
          getBaseReading('言っ', '動詞,自立,*,*,五段・ワ行促音便,連用タ接続,言う,イッ,イッ'),
          'イウ',
        );
        expect(getBaseReading('見', '動詞,自立,*,*,一段,連用形,見る,ミ,ミ'), 'ミル');
        expect(
          getBaseReading('信じ', '動詞,自立,*,*,一段,連用形,信じる,シンジ,シンジ'),
          'シンジル',
        );
        expect(
          getBaseReading('下さい', '動詞,非自立,*,*,五段・ラ行特殊,命令ｉ,下さる,クダサイ,クダサイ'),
          'クダサル',
        );
      });

      test('Conjugated adjectives', () {
        expect(
          getBaseReading('辛かっ', '形容詞,自立,*,*,形容詞・アウオ段,連用タ接続,辛い,ツラカッ,ツラカッ'),
          'ツライ',
        );
        expect(
          getBaseReading('無かっ', '助動詞,*,*,*,形容詞・イ段,連用タ接続,無い,ナカッ,ナカッ'),
          'ナイ',
        );
      });

      test('来る', () {
        expect(getBaseReading('来', '動詞,自立,*,*,カ変・来ル,連用形,来る,キ,キ'), 'クル');
        expect(getBaseReading('来い', '動詞,自立,*,*,カ変・来ル,命令ｉ,来る,コイ,コイ'), 'クル');
        expect(
          getBaseReading('やって来', '動詞,自立,*,*,カ変・来ル,連用形,やって来る,ヤッテキ,ヤッテキ'),
          'ヤッテクル',
        );
      });

      test('Unchanged reading', () {
        // Base form
        expect(getBaseReading('書く', '動詞,自立,*,*,五段・カ行イ音便,基本形,書く,カク,カク'), 'カク');
        // Not conjugated
        expect(getBaseReading('勉強', '名詞,サ変接続,*,*,*,*,勉強,ベンキョウ,ベンキョー'), 'ベンキョウ');
        // Surface and base form do not share a stem
        expect(getBaseReading('云っ', '動詞,自立,*,*,五段・ワ行促音便,連用タ接続,言う,イッ,イッ'), 'イッ');
        // Reading does not end with the kana of the surface
        expect(getBaseReading('入り', '動詞,自立,*,*,五段・ラ行,連用形,入る,ハイ,ハイ'), 'ハイ');
      });
    });

    test('getPartOfSpeech', () {
      // Features as given by mecab with ipadic
      PartOfSpeech? getPartOfSpeech(String features) =>
          service.getPartOfSpeech(features.split(','));

      expect(
        getPartOfSpeech('助詞,格助詞,一般,*,*,*,を,ヲ,ヲ'),
        PartOfSpeech.particle,
      );
      expect(
        getPartOfSpeech('助動詞,*,*,*,特殊・タイ,基本形,たい,タイ,タイ'),
        PartOfSpeech.auxiliary,
      );
      expect(
        getPartOfSpeech('動詞,自立,*,*,五段・マ行,連用タ接続,飲む,ノン,ノン'),
        PartOfSpeech.verbGodanM,
      );
      expect(
        getPartOfSpeech('副詞,一般,*,*,*,*,もう,モウ,モー'),
        PartOfSpeech.adverb,
      );
      expect(
        getPartOfSpeech('接続詞,*,*,*,*,*,かつ,カツ,カツ'),
        PartOfSpeech.conjunction,
      );
      expect(
        getPartOfSpeech('感動詞,*,*,*,*,*,うん,ウン,ウン'),
        PartOfSpeech.interjection,
      );
      expect(
        getPartOfSpeech('連体詞,*,*,*,*,*,ある,アル,アル'),
        PartOfSpeech.adjectivePn,
      );
      expect(
        getPartOfSpeech('接頭詞,名詞接続,*,*,*,*,ど,ド,ド'),
        PartOfSpeech.prefix,
      );
      // Nominalizer の and its contraction ん are dependent nouns in mecab
      expect(
        getPartOfSpeech('名詞,非自立,一般,*,*,*,の,ノ,ノ'),
        PartOfSpeech.particle,
      );
      expect(
        getPartOfSpeech('名詞,非自立,一般,*,*,*,ん,ン,ン'),
        PartOfSpeech.particle,
      );
      expect(
        getPartOfSpeech('名詞,固有名詞,人名,姓,*,*,田中,タナカ,タナカ'),
        PartOfSpeech.nounProper,
      );
      expect(
        getPartOfSpeech('名詞,代名詞,一般,*,*,*,ここ,ココ,ココ'),
        PartOfSpeech.pronoun,
      );
      // そう in 降りそう and 降るそう
      expect(
        getPartOfSpeech('名詞,接尾,助動詞語幹,*,*,*,そう,ソウ,ソー'),
        PartOfSpeech.auxiliary,
      );
      expect(
        getPartOfSpeech('名詞,特殊,助動詞語幹,*,*,*,そう,ソウ,ソー'),
        PartOfSpeech.auxiliary,
      );
      // Other nouns and adjectives have none so their kana tokens are ranked by
      // frequency
      expect(getPartOfSpeech('名詞,非自立,助動詞語幹,*,*,*,よう,ヨウ,ヨー'), isNull);
      expect(getPartOfSpeech('名詞,非自立,一般,*,*,*,ところ,トコロ,トコロ'), isNull);
      expect(
        getPartOfSpeech('形容詞,自立,*,*,形容詞・イ段,基本形,優しい,ヤサシイ,ヤサシイ'),
        isNull,
      );
    });
  });
}
