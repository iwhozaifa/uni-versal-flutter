/// Pure validators for the admin edit forms (unit tested).
abstract final class RecordValidators {
  /// Optional URL; when given it must be http(s) with a host.
  static String? url(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return null;
    final uri = Uri.tryParse(s.startsWith('http') ? s : 'https://$s');
    if (uri == null || uri.host.isEmpty || !uri.host.contains('.')) return 'Enter a valid web address';
    return null;
  }

  /// Optional whole-number PKR fee; must be > 0 and below a sanity cap.
  static String? fee(String? v) {
    final s = (v ?? '').replaceAll(RegExp(r'[,\s]'), '');
    if (s.isEmpty) return null;
    final n = int.tryParse(s);
    if (n == null) return 'Numbers only, e.g. 185000';
    if (n <= 0) return 'Fee must be more than zero';
    if (n > 5000000) return 'That looks too high for one semester';
    return null;
  }

  static int? parseFee(String? v) {
    final s = (v ?? '').replaceAll(RegExp(r'[,\s]'), '');
    return s.isEmpty ? null : int.tryParse(s);
  }

  /// Deadline must not be before the opening date.
  static String? deadline(DateTime? open, DateTime? deadline) {
    if (open == null || deadline == null) return null;
    return deadline.isBefore(open) ? 'Deadline can\'t be before applications open' : null;
  }
}
