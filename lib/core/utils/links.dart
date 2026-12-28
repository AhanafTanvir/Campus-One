import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a web page in the browser, and says so when it cannot.
Future<void> openLink(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } on Object {
    // Reported below.
  }
  if (!opened) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open the browser.')),
    );
  }
}
