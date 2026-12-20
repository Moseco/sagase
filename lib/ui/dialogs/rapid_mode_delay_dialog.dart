import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:sagase/app/app.locator.dart';
import 'package:sagase/services/shared_preferences_service.dart';
import 'package:sagase/utils/constants.dart'
    show defaultRapidModeDelay, rapidModeDelayOptions;
import 'package:stacked_services/stacked_services.dart';

class RapidModeDelayDialog extends HookWidget {
  final _sharedPreferencesService = locator<SharedPreferencesService>();

  final DialogRequest request;
  final Function(DialogResponse) completer;

  RapidModeDelayDialog({
    required this.request,
    required this.completer,
    super.key,
  });

  String _getTitle(int milliseconds) {
    return switch (milliseconds) {
      0 => 'No delay',
      1000 => '1 second',
      1500 => '1.5 seconds',
      _ => '$milliseconds ms',
    };
  }

  @override
  Widget build(BuildContext context) {
    final selected = useState(
      useMemoized(() {
        // The saved delay might no longer be one of the options
        final saved = _sharedPreferencesService.getRapidModeDelay();
        return rapidModeDelayOptions.contains(saved)
            ? saved
            : defaultRapidModeDelay;
      }),
    );
    return Dialog(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 20),
              child: Text(
                'Rapid mode delay',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
            ),
            Text(
              _getTitle(selected.value),
              style: const TextStyle(fontSize: 18),
            ),
            Slider(
              value: rapidModeDelayOptions.indexOf(selected.value).toDouble(),
              max: rapidModeDelayOptions.length - 1,
              divisions: rapidModeDelayOptions.length - 1,
              semanticFormatterCallback: (value) =>
                  _getTitle(rapidModeDelayOptions[value.round()]),
              onChanged: (value) =>
                  selected.value = rapidModeDelayOptions[value.round()],
              onChangeEnd: (value) => _sharedPreferencesService
                  .setRapidModeDelay(rapidModeDelayOptions[value.round()]),
            ),
          ],
        ),
      ),
    );
  }
}
