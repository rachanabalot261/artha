import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/sms_service.dart';
import '../database/database_helper.dart';
import '../models/month_totals.dart';
import '../models/transaction_model.dart';

/// The time, so that tests can set it
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

final databaseProvider = Provider((_) => DatabaseHelper.instance);

final smsServiceProvider = Provider((_) => const SmsService());

/// Which month the user is looking at
final selectedMonthProvider =
    StateProvider<DateTime>((ref) => ref.read(clockProvider)());

/// Transactions of the selected month, read again when the month changes
final monthlyTransactionsProvider =
    FutureProvider<List<TransactionModel>>((ref) {
  final d = ref.watch(selectedMonthProvider);
  return ref.watch(databaseProvider).byMonth(d.year, d.month);
});

/// Spending by category, for the coloured bar
final categoryTotalsProvider = FutureProvider<Map<String, double>>((ref) {
  final d = ref.watch(selectedMonthProvider);
  return ref.watch(databaseProvider).categoryTotals(d.year, d.month);
});

final monthlyIncomeProvider = FutureProvider<double>((ref) {
  final d = ref.watch(selectedMonthProvider);
  return ref.watch(databaseProvider).income(d.year, d.month);
});

final monthlySpentProvider = FutureProvider<double>((ref) {
  final d = ref.watch(selectedMonthProvider);
  return ref.watch(databaseProvider).spent(d.year, d.month);
});

/// The last six months, for the bar chart
final trend6Provider = FutureProvider<List<MonthTotals>>((ref) =>
    ref.watch(databaseProvider).trend6Months(ref.watch(clockProvider)()));

/// False on a new phone: then the dashboard says welcome
final hasPaymentsProvider =
    FutureProvider((ref) => ref.watch(databaseProvider).hasPayments());

/// True while messages are read, so that nobody starts a second import
final isImportingProvider = StateProvider<bool>((_) => false);

final transactionActionsProvider = Provider(TransactionActions.new);

/// Everything that changes the payments. All screens reload afterwards.
class TransactionActions {
  TransactionActions(this._ref);
  final Ref _ref;

  DatabaseHelper get _db => _ref.read(databaseProvider);

  Future<void> add(TransactionModel t) async {
    await _db.insert(t);
    refresh();
  }

  Future<void> update(TransactionModel t) async {
    await _db.update(t);
    refresh();
  }

  Future<void> delete(int id) async {
    await _db.delete(id);
    refresh();
  }

  /// Reads the messages of the last twelve months and stores the payments
  /// that are new. Runs only when the user asks for it.
  Future<ImportResult> importSms() async {
    final importing = _ref.read(isImportingProvider.notifier);
    importing.state = true;
    try {
      final now = _ref.read(clockProvider)();
      final found = await _ref
          .read(smsServiceProvider)
          .readSmsTransactions(DateTime(now.year - 1, now.month, now.day));
      final added = await _db.insertNew(found);
      refresh();
      return ImportResult(found: found.length, added: added);
    } finally {
      importing.state = false;
    }
  }

  void refresh() {
    _ref.invalidate(monthlyTransactionsProvider);
    _ref.invalidate(categoryTotalsProvider);
    _ref.invalidate(monthlyIncomeProvider);
    _ref.invalidate(monthlySpentProvider);
    _ref.invalidate(trend6Provider);
    _ref.invalidate(hasPaymentsProvider);
  }
}

class ImportResult {
  final int found, added;
  const ImportResult({required this.found, required this.added});
}
