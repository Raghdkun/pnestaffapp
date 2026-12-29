import 'package:material_ui/material_ui.dart';
import 'package:pnestaffapp/core/constants/app_constants.dart';
import 'package:pnestaffapp/core/extensions/context_extensions.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [AppConstants.privacyPolicyUrl] in the browser. Both stores require
/// an in-app link to the privacy policy.
Future<void> openPrivacyPolicy(BuildContext context) async {
  const url = AppConstants.privacyPolicyUrl;
  if (url == null) return;
  final opened = await launchUrl(
    Uri.parse(url),
    mode: LaunchMode.externalApplication,
  );
  if (!opened && context.mounted) {
    context.showSnack(context.l10n.openLinkFailed);
  }
}

/// A text button that opens the privacy policy; renders nothing until
/// [AppConstants.privacyPolicyUrl] is set.
class PrivacyPolicyLink extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    if (AppConstants.privacyPolicyUrl == null) return const SizedBox.shrink();
    return TextButton(
      onPressed: () => openPrivacyPolicy(context),
      child: Text(context.l10n.privacyPolicy),
    );
  }
}
