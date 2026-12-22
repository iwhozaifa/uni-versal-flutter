/// Pure validators for the admin edit form (unit tested).
abstract final class RecordValidators {
  static int? parseFee(String? v) => int.tryParse((v ?? '').replaceAll(RegExp(r'[,\s]'), ''));

  /// Optional whole-number PKR fee; must be above zero and below a sanity cap.
  static String? fee(String? v) {
    if ((v ?? '').trim().isEmpty) return null;
    final n = parseFee(v);
    return n == null || n <= 0 || n > 5000000 ? 'Enter a fee between 1 and 5,000,000' : null;
  }

  /// Deadline must not be before the opening date.
  static String? deadline(DateTime? open, DateTime? deadline) =>
      open != null && deadline != null && deadline.isBefore(open) ? "Deadline can't be before opening" : null;
}
