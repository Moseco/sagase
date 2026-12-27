import 'package:flutter/material.dart';
import 'package:sagase/app/app.locator.dart';
import 'package:sagase/services/firebase_service.dart';
import 'package:sagase/ui/bottom_sheets/base_bottom_sheet.dart';
import 'package:sagase/ui/widgets/logging_choice.dart';
import 'package:stacked_services/stacked_services.dart';
import 'package:url_launcher/url_launcher.dart';

class PrivacyUpdateBottomSheet extends StatelessWidget {
  final SheetRequest request;
  final Function(SheetResponse) completer;

  const PrivacyUpdateBottomSheet({
    required this.request,
    required this.completer,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: BaseBottomSheet(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.privacy_tip_outlined,
                  size: 40,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  'Review your privacy settings',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Choose whether to share basic usage analytics and crash reports to help improve Sagase.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'No personally identifying information is collected. You can always update your choice in the settings.',
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse(r'https://hammarlund.dev/sagase/privacy'),
                  ).catchError((_) => false),
                  child: const Text('Open privacy policy'),
                ),
                const SizedBox(height: 8),
                LoggingChoice(
                  onChoice: (analytics, crashlytics) {
                    locator<FirebaseService>().setCollectionChoices(
                      analytics: analytics,
                      crashlytics: crashlytics,
                    );
                    completer(SheetResponse(confirmed: true));
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
