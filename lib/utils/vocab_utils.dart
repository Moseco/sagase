import 'package:sagase_dictionary/sagase_dictionary.dart';

extension VocabExtension on Vocab {
  // Reading the vocab is shown with
  // Vocab shown in kana use the first reading as it is the most common kana form
  VocabReading get primaryReading {
    if (primaryWriting == null || isUsuallyKanaAlone()) return readings[0];
    return primaryPairReading;
  }
}
