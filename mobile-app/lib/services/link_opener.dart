import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Gets a fresh signed URL (they expire after 1 hour) and opens it in the browser / PDF viewer.
/// Android also needs the `<queries>` VIEW https intent in AndroidManifest.xml (Member 1, C5).
Future<void> openSignedLink(BuildContext context, Future<String> Function() getUrl) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final url = await getUrl();
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok) throw Exception('No app on this phone can open this file.');
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(friendlyError(e))));
  }
}

/// "Exception: File too large" → "File too large"
String friendlyError(Object e) => '$e'.replaceFirst('Exception: ', '');