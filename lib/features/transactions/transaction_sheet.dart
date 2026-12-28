import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/models/category_model.dart';
import '../../core/models/transaction_model.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/theme/app_theme.dart';

/// Opens the sheet for a new transaction, or to correct [tx].
void showTransactionSheet(BuildContext context, [TransactionModel? tx]) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _TransactionSheet(tx),
  );
}

class _TransactionSheet extends ConsumerStatefulWidget {
  final TransactionModel? tx;
  const _TransactionSheet(this.tx);

  @override
  ConsumerState<_TransactionSheet> createState() => _TransactionSheetState();
}

class _TransactionSheetState extends ConsumerState<_TransactionSheet> {
  late final _name = TextEditingController(text: widget.tx?.merchant);
  late final _amount = TextEditingController(
      text: widget.tx == null ? '' : rupees(widget.tx!.amount).substring(1));
  late String _type = widget.tx?.type ?? 'debit';
  late String _category =
      CategoryModel.byName(widget.tx?.category ?? 'Other').name;
  String? _nameError, _amountError, _saveError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final amount = parseAmount(_amount.text);
    setState(() {
      _nameError = name.isEmpty ? 'Who was it?' : null;
      _amountError = amount == null ? 'Like 450 or 1,200.50' : null;
      _saveError = null;
    });
    if (name.isEmpty || amount == null || _saving) return;

    _saving = true;
    try {
      await _store(name, amount);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saveError = 'That could not be saved. Try again.');
    } finally {
      _saving = false;
    }
  }

  Future<void> _store(String name, double amount) async {
    final actions = ref.read(transactionActionsProvider);
    final old = widget.tx;
    if (old != null) {
      return actions.update(old.copyWith(
          merchant: name, amount: amount, category: _category, type: _type));
    }
    final now = ref.read(clockProvider)();
    await actions.add(TransactionModel(
      merchant: name,
      amount: amount,
      category: _category,
      type: _type,
      date: now,
      source: 'manual',
    ));
    // Show the month in which the new one is
    if (mounted) ref.read(selectedMonthProvider.notifier).state = now;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.tx == null ? 'Add Transaction' : 'Edit Transaction',
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
                labelText: 'Merchant / Description', errorText: _nameError),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            decoration: InputDecoration(
                labelText: 'Amount (₹)', errorText: _amountError),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _type,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'debit', child: Text('Paid')),
                    DropdownMenuItem(value: 'credit', child: Text('Received')),
                  ],
                  onChanged: (v) => setState(() => _type = v!),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final c in CategoryModel.all)
                      DropdownMenuItem(
                          value: c.name,
                          child: Text(c.name, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setState(() => _category = v!),
                ),
              ),
            ],
          ),
          if (_category == CategoryModel.transfer)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                  'For money between your own accounts. It does not count as '
                  'income or spending.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ),
          if (_saveError != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_saveError!,
                  style:
                      const TextStyle(color: AppColors.expense, fontSize: 12)),
            ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: _save, child: const Text('Save')),
          ),
        ],
      ),
    );
  }
}
