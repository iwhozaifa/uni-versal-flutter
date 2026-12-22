import 'package:intl/intl.dart';

abstract final class Fmt {
  static final _pkr = NumberFormat.decimalPattern('en_PK');
  static final _date = DateFormat('d MMM yyyy');

  /// "Rs 185,000"
  static String pkr(int? amount) => amount == null ? '-' : 'Rs ${_pkr.format(amount)}';

  static String date(DateTime? d) => d == null ? '-' : _date.format(d);
}
