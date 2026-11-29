import 'package:sagase_dictionary/sagase_dictionary.dart';

extension VocabExtension on Vocab {
  // Reading the vocab is shown with, the same one as the main form of the vocab view
  VocabReading get primaryReading {
    if (primaryWriting == null) return _firstReading((_) => true);

    if (isUsuallyKanaAlone()) {
      // Shown in kana, use the first reading as it is the most common kana form
      // Readings only associated with search-only writings are not shown
      final writings = {for (final e in regularWritings) e.writing};
      return _firstReading(
        (reading) =>
            reading.associatedWritings == null ||
            reading.associatedWritings!.isEmpty ||
            reading.associatedWritings!.any(writings.contains),
      );
    }

    return primaryWritingReading;
  }

  // First reading that belongs to the primary writing
  // Vocab without a writing use the first reading
  VocabReading get primaryWritingReading {
    final writing = primaryWriting;
    if (writing == null) return _firstReading((_) => true);

    return _firstReading(
      (reading) =>
          reading.associatedWritings?.contains(writing.writing) ?? true,
    );
  }

  // Search-only readings are never shown
  VocabReading _firstReading(bool Function(VocabReading) test) {
    return readings.firstWhere(
      (reading) => !reading.isSearchOnlyForm && test(reading),
      orElse: () => readings[0],
    );
  }
}
