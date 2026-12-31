import 'package:url_launcher/url_launcher.dart';

import 'config/app_config.dart';

/// Opens a page of the website in the phone's browser, where people sign in with the same account.
Future<void> openWebsite(String path) async {
  await launchUrl(Uri.parse('${AppConfig.webBaseUrl}$path'), mode: LaunchMode.externalApplication);
}
