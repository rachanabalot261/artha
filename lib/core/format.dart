import 'package:intl/intl.dart';

/// "₹1,23,456" with Indian grouping, and paise only if there are any.
String rupees(double amount) {
  final whole = amount == amount.roundToDouble();
  final digits = NumberFormat(whole ? '#,##,##0' : '#,##,##0.00');
  return '${amount < 0 ? '−' : ''}₹${digits.format(amount.abs())}';
}

/// "₹1.5L" for 1,50,000 and "₹5.0K" for 5,000, for small spaces.
String compactRupees(double amount) {
  final v = amount.abs();
  final text = v >= 100000
      ? '${(v / 100000).toStringAsFixed(1)}L'
      : v >= 1000
          ? '${(v / 1000).toStringAsFixed(1)}K'
          : v.toStringAsFixed(0);
  return '${amount < 0 ? '−' : ''}₹$text';
}

/// Reads an amount as people type it: "450", "1,200.50", "₹ 99".
/// Returns null if it is no amount above zero.
double? parseAmount(String text) {
  final value = double.tryParse(text.replaceAll(RegExp(r'[₹,\s]'), ''));
  return value != null && value.isFinite && value > 0 ? value : null;
}
