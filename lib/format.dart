import 'package:intl/intl.dart';

/// Lightweight currency + number formatting used across Nemo.
/// Uses Indian grouping for rupees which reads naturally for the target user.
final _inr = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

final _inrDecimal = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

String money(num value, {bool decimals = false}) {
  final v = value.abs();
  final s = decimals ? _inrDecimal.format(v) : _inr.format(v);
  return value < 0 ? '-$s' : s;
}

String moneyShort(num value) {
  final v = value.abs();
  String out;
  if (v >= 10000000) {
    out = '₹${(v / 10000000).toStringAsFixed(1)}Cr';
  } else if (v >= 100000) {
    out = '₹${(v / 100000).toStringAsFixed(2)}L';
  } else if (v >= 1000) {
    out = '₹${(v / 1000).toStringAsFixed(1)}k';
  } else {
    out = '₹${v.toStringAsFixed(0)}';
  }
  return value < 0 ? '-$out' : out;
}

String pct(num value) => '${value.toStringAsFixed(0)}%';

String dayLabel(DateTime d) => DateFormat('d MMM').format(d);
String monthLabel(DateTime d) => DateFormat('MMMM yyyy').format(d);
