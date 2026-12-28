import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/format.dart';
import '../../core/models/category_model.dart';
import '../../core/models/transaction_model.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_error.dart';
import 'transaction_sheet.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _q = '';
  final _swiped = <int>{}; // gone from the screen before the database knows

  Future<void> _delete(int id) async {
    setState(() => _swiped.add(id));
    try {
      await ref.read(transactionActionsProvider).delete(id);
    } catch (_) {
      // The payment is still there. Show it again, once the old tile is gone.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      setState(() => _swiped.remove(id));
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That could not be deleted')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(monthlyTransactionsProvider);
    final month = ref.watch(selectedMonthProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Transactions, ${DateFormat('MMM yyyy').format(month)}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search...',
                prefixIcon: Icon(Icons.search, size: 20),
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
        ),
      ),
      body: txAsync.when(
        data: (all) {
          // Filter by search query
          final q = _q.trim().toLowerCase();
          final list = all
              .where((t) =>
                  !_swiped.contains(t.id) &&
                  (t.merchant.toLowerCase().contains(q) ||
                      t.category.toLowerCase().contains(q)))
              .toList();

          if (list.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 56, color: AppColors.textMuted),
                  SizedBox(height: 12),
                  Text('No transactions',
                      style: TextStyle(color: AppColors.textMuted)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: list.length,
            itemBuilder: (_, i) => _TxTile(
              tx: list[i],
              onTap: () => showTransactionSheet(context, list[i]),
              onDelete: () => _delete(list[i].id!),
            ),
          );
        },
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.purple)),
        error: (_, __) => Center(
            child: LoadError(
                onRetry: ref.read(transactionActionsProvider).refresh)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTransactionSheet(context),
        backgroundColor: AppColors.purple,
        icon: const Icon(Icons.add),
        label: const Text('Add', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _TxTile extends StatelessWidget {
  final TransactionModel tx;
  final VoidCallback onTap, onDelete;
  const _TxTile(
      {required this.tx, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final isDebit = tx.type == 'debit';

    return Dismissible(
      key: ValueKey(tx.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.expense.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: AppColors.expense),
      ),
      confirmDismiss: (_) => showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          backgroundColor: AppColors.card,
          title: const Text('Delete?'),
          content: Text('Remove ${tx.merchant}?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: const Text('Cancel')),
            TextButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: const Text('Delete',
                    style: TextStyle(color: AppColors.expense))),
          ],
        ),
      ),
      onDismissed: (_) => onDelete(),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              // Category emoji icon
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: (isDebit ? AppColors.expense : AppColors.income)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    CategoryModel.byName(tx.category).icon,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tx.merchant,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14),
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(
                      '${tx.category} • ${DateFormat('d MMM').format(tx.date)}',
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Amount: red for paid, green for received
              Text(
                '${isDebit ? '−' : '+'}${rupees(tx.amount)}',
                style: TextStyle(
                  color: isDebit ? AppColors.expense : AppColors.income,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
