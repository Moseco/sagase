import 'package:flutter/material.dart';

class LoggingChoice extends StatefulWidget {
  final bool initialAnalyticsEnabled;
  final bool initialCrashlyticsEnabled;

  final void Function(bool analytics, bool crashlytics) onChoice;
  final void Function(bool analytics, bool crashlytics)? onChanged;

  const LoggingChoice({
    required this.onChoice,
    this.onChanged,
    this.initialAnalyticsEnabled = false,
    this.initialCrashlyticsEnabled = false,
    super.key,
  });

  @override
  State<LoggingChoice> createState() => _LoggingChoiceState();
}

class _LoggingChoiceState extends State<LoggingChoice> {
  bool _showMoreSettings = false;
  late bool _analyticsEnabled = widget.initialAnalyticsEnabled;
  late bool _crashlyticsEnabled = widget.initialCrashlyticsEnabled;

  void _setAnalyticsEnabled(bool value) {
    setState(() => _analyticsEnabled = value);
    widget.onChanged?.call(_analyticsEnabled, _crashlyticsEnabled);
  }

  void _setCrashlyticsEnabled(bool value) {
    setState(() => _crashlyticsEnabled = value);
    widget.onChanged?.call(_analyticsEnabled, _crashlyticsEnabled);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      child: _showMoreSettings ? _buildSwitches() : _buildButtons(),
    );
  }

  Widget _buildButtons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: () => widget.onChoice(true, true),
          child: const Text('Share'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => widget.onChoice(false, false),
          child: const Text("Don't share"),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => setState(() => _showMoreSettings = true),
          child: const Text('Choose what to share'),
        ),
      ],
    );
  }

  Widget _buildSwitches() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          title: const Text('Analytics', style: TextStyle(fontSize: 18)),
          subtitle: const Text('Basic usage analytics'),
          activeThumbColor: Theme.of(context).colorScheme.primary,
          value: _analyticsEnabled,
          onChanged: _setAnalyticsEnabled,
        ),
        SwitchListTile(
          title: const Text('Crash reports', style: TextStyle(fontSize: 18)),
          subtitle: const Text('Reports sent when the app crashes'),
          activeThumbColor: Theme.of(context).colorScheme.primary,
          value: _crashlyticsEnabled,
          onChanged: _setCrashlyticsEnabled,
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () =>
              widget.onChoice(_analyticsEnabled, _crashlyticsEnabled),
          child: const Text('Save choices'),
        ),
      ],
    );
  }
}
