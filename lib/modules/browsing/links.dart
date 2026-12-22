import 'package:url_launcher/url_launcher.dart';

import '../data_backend/models/university.dart';

abstract final class Links {
  /// Google Maps search URL (opens the Maps app if installed).
  static Uri mapsFor(University u) => Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': u.mapsQuery ?? [u.name, u.address, u.city.label, 'Pakistan'].whereType<String>().join(', '),
  });

  /// Opens [url] outside the app; adds https:// when the site was stored bare.
  static Future<bool> open(String url) =>
      launchUrl(Uri.parse(url.startsWith('http') ? url : 'https://$url'), mode: LaunchMode.externalApplication);
}
