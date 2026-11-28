import 'package:intl/intl.dart';

abstract final class Fmt {
  /// The app's clock. Screen tests pin it so their screenshots don't change from day to day.
  static DateTime Function() now = DateTime.now;

  static final _pkr = NumberFormat.decimalPattern('en_PK');
  static final _date = DateFormat('d MMM yyyy');
  static final _dateShort = DateFormat('d MMM');

  /// "Rs 185,000"
  static String pkr(int? amount) => amount == null ? '—' : 'Rs ${_pkr.format(amount)}';

  /// Compact, in the local lakh convention: "Rs 85k", "Rs 1.9 lac".
  static String pkrShort(int? amount) {
    if (amount == null) return '—';
    if (amount >= 100000) {
      final lac = amount / 100000;
      final s = lac >= 10 ? lac.toStringAsFixed(0) : lac.toStringAsFixed(1);
      return 'Rs ${s.endsWith('.0') ? s.substring(0, s.length - 2) : s} lac';
    }
    if (amount >= 1000) return 'Rs ${(amount / 1000).round()}k';
    return 'Rs $amount';
  }

  static String date(DateTime? d) => d == null ? '—' : _date.format(d);
  static String dateShort(DateTime? d) => d == null ? '—' : _dateShort.format(d);

  /// Whole days from today to [d] (negative if past).
  static int daysUntil(DateTime d, [DateTime? now]) {
    final n = now ?? Fmt.now();
    final today = DateTime(n.year, n.month, n.day);
    return DateTime(d.year, d.month, d.day).difference(today).inDays;
  }

  static String relativeDays(int days) {
    if (days == 0) return 'today';
    if (days == 1) return 'tomorrow';
    if (days == -1) return 'yesterday';
    if (days > 0) return 'in $days days';
    return '${-days} days ago';
  }

  static String plural(int n, String one, [String? many]) => '$n ${n == 1 ? one : (many ?? '${one}s')}';
}
