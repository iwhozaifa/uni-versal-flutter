import 'package:url_launcher/url_launcher.dart';

import '../data_backend/models/university.dart';

abstract final class Links {
  /// Google Maps search URL for a university (opens the Maps app if installed).
  static Uri mapsFor(University u) {
    final q = (u.mapsQuery?.trim().isNotEmpty ?? false)
        ? u.mapsQuery!.trim()
        : [u.name, u.address, u.city.label, 'Pakistan'].where((s) => s != null && s.trim().isNotEmpty).join(', ');
    return Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': q});
  }

  /// Opens [uri] outside the app. Returns false if nothing could handle it.
  static Future<bool> open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Uri? web(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    final s = url.trim();
    return Uri.tryParse(s.startsWith('http') ? s : 'https://$s');
  }
}
