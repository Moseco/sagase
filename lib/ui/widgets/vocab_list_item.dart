import 'package:flutter/material.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';
import 'package:sagase/ui/widgets/common_vocab.dart';
import 'package:sagase/utils/vocab_utils.dart';

class VocabListItem extends StatelessWidget {
  final Vocab vocab;
  final void Function()? onPressed;
  final bool showCommonWord;

  const VocabListItem({
    required this.vocab,
    this.onPressed,
    this.showCommonWord = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    late final String title;
    final writing = vocab.primaryWriting;
    final reading = vocab.primaryReading;
    final kanaOnlyForm = reading.associatedWritings?.isEmpty ?? false;
    if (writing != null && !kanaOnlyForm) {
      // The reading in the brackets is always the one that belongs to the writing
      title = '${writing.writing}【${vocab.primaryWritingReading.reading}】';
    } else {
      title = reading.reading;
    }

    final definitionBuffer = StringBuffer();
    definitionBuffer.write(vocab.definitions[0].definition);
    for (int i = 1; i < vocab.definitions.length; i++) {
      definitionBuffer.write('; ');
      definitionBuffer.write(vocab.definitions[i].definition);
    }

    return InkWell(
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  Text(
                    definitionBuffer.toString(),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            if (vocab.common && showCommonWord) const CommonVocab(fontSize: 10),
          ],
        ),
      ),
    );
  }
}
