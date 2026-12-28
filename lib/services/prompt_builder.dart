import 'package:intl/intl.dart';
import '../core/database/database_helper.dart';

/// At most this many single payments are sent with a question.
const maxPaymentsSent = 12;

/// The text about the user's money that is sent with each question.
///
/// This is all that the model gets to know. The messages themselves, account
/// digits and reference numbers are never in it.
Future<String> buildContext(DatabaseHelper db, DateTime now) async {
  final income = await db.income(now.year, now.month);
  final spent = await db.spent(now.year, now.month);
  final categories = await db.categoryTotals(now.year, now.month);
  final lastWeek = await db.byRange(DateTime(now.year, now.month, now.day - 6),
      DateTime(now.year, now.month, now.day + 1));
  final trend = await db.trend6Months(now);
  String money(double v) => '₹${v.toStringAsFixed(0)}';

  final b = StringBuffer()
    ..writeln('=== USER FINANCIAL DATA ===')
    ..writeln('Today: ${DateFormat('d MMM yyyy').format(now)}')
    ..writeln()
    ..writeln('This month so far:')
    ..writeln('  Income: ${money(income)}')
    ..writeln('  Spent: ${money(spent)}')
    ..writeln('  Left over: ${money(income - spent)}')
    ..writeln()
    ..writeln('Spent this month by category:');
  categories.forEach((name, sum) => b.writeln('  $name: ${money(sum)}'));

  b
    ..writeln()
    ..writeln('Last 7 days (the newest $maxPaymentsSent at most):');
  for (final t in lastWeek.take(maxPaymentsSent)) {
    final what = t.type == 'debit' ? 'paid to' : 'received from';
    b.writeln('  ${t.date.day}/${t.date.month} ${money(t.amount)} $what '
        '${t.merchant} [${t.category}]');
  }

  b
    ..writeln()
    ..writeln('Last six months:');
  for (final m in trend) {
    b.writeln('  ${DateFormat('MMM yyyy').format(m.month)}: '
        'income ${money(m.income)}, spent ${money(m.spent)}');
  }
  return b.toString();
}
