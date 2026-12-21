import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:sagase/utils/hiragana_input_formatter.dart';
import 'package:sagase/utils/romaji_converter.dart';

/// Text field with a submit button used by typing based practice tools.
///
/// When [convertToHiragana] is true, romaji is converted to hiragana while the
/// user types and the answer passed to [onSubmit] is fully converted.
/// While [showingAnswer] is true the input is locked and shown in green if
/// [answerCorrect] or red otherwise, and the submit button changes to a next
/// button. If [onRetry] is provided, deleting text while a wrong answer is
/// shown clears the input and calls it so that a typo can be corrected.
/// While [skipPending] is true the hint tells the user that submitting the
/// empty input again reveals the answer, and [onSkipCancel] is called as soon
/// as the user types something so that the skip has to be confirmed again.
/// If [shouldAutoSubmit] is provided, the input is submitted as soon as it
/// returns true for the typed answer. If [onAutoAdvance] is provided, it is
/// called once a correct answer has been shown for [autoAdvanceDelay] to move
/// on without any input from the user. It can be called right after the user
/// moved on, before this widget is rebuilt, so it should check that the answer
/// is still shown.
class TypingAnswerBar extends HookWidget {
  final TextEditingController controller;
  final void Function(String answer) onSubmit;
  final bool showingAnswer;
  final bool answerCorrect;
  final void Function()? onRetry;
  final bool convertToHiragana;
  final String? hintText;
  final bool skipPending;
  final void Function()? onSkipCancel;
  final bool Function(String answer)? shouldAutoSubmit;
  final void Function()? onAutoAdvance;
  final Duration autoAdvanceDelay;

  static const skipHintText = 'Submit again to reveal the answer';

  const TypingAnswerBar({
    required this.controller,
    required this.onSubmit,
    this.showingAnswer = false,
    this.answerCorrect = false,
    this.onRetry,
    this.convertToHiragana = false,
    this.hintText,
    this.skipPending = false,
    this.onSkipCancel,
    this.shouldAutoSubmit,
    this.onAutoAdvance,
    this.autoAdvanceDelay = Duration.zero,
    super.key,
  });

  String _finalize(String text) =>
      convertToHiragana ? romajiToHiragana(text, finalize: true) : text;

  void _submit() {
    if (!showingAnswer) {
      final finalized = _finalize(controller.text);
      if (finalized != controller.text) {
        controller.value = TextEditingValue(
          text: finalized,
          selection: TextSelection.collapsed(offset: finalized.length),
        );
      }
    }
    onSubmit(controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final answerColor = answerCorrect ? Colors.green : Colors.red;

    // Only move on while the route is on top so that an open dialog pauses it
    final route = ModalRoute.of(context);
    bool isCurrentRoute() => route?.isCurrent ?? true;
    final autoAdvance = onAutoAdvance != null &&
        showingAnswer &&
        answerCorrect &&
        isCurrentRoute();
    useEffect(() {
      if (!autoAdvance) return null;
      final timer = Timer(autoAdvanceDelay, () {
        // Popping the route does not rebuild it so check again
        if (isCurrentRoute()) onAutoAdvance!();
      });
      return timer.cancel;
    }, [autoAdvance, autoAdvanceDelay]);

    return Card(
      elevation: 8,
      margin: EdgeInsets.only(
        left: 8,
        right: 8,
        bottom: 8 + MediaQuery.of(context).padding.bottom * 1.2,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: controller,
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  maxLines: 1,
                  textInputAction: TextInputAction.done,
                  onEditingComplete: _submit,
                  onChanged: (value) {
                    if (showingAnswer) {
                      onRetry?.call();
                      return;
                    }
                    if (skipPending && value.isNotEmpty) {
                      onSkipCancel?.call();
                    }
                    if (shouldAutoSubmit?.call(_finalize(value)) ?? false) {
                      _submit();
                    }
                  },
                  inputFormatters: [
                    TextInputFormatter.withFunction((oldValue, newValue) {
                      if (!showingAnswer) return newValue;
                      if (onRetry != null &&
                          !answerCorrect &&
                          newValue.text.length < oldValue.text.length) {
                        return TextEditingValue.empty;
                      }
                      return oldValue;
                    }),
                    if (convertToHiragana) const HiraganaInputFormatter(),
                  ],
                  showCursor: !showingAnswer,
                  style: showingAnswer ? TextStyle(color: answerColor) : null,
                  decoration: InputDecoration(
                    hintText: skipPending ? skipHintText : hintText,
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: _submit,
              child: Container(
                margin: const EdgeInsets.all(4),
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 24,
                ),
                decoration: BoxDecoration(
                  color: showingAnswer ? answerColor : Colors.green,
                  borderRadius: const BorderRadius.all(Radius.circular(20)),
                ),
                child: Icon(
                  showingAnswer ? Icons.arrow_forward : Icons.check,
                  color: Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
