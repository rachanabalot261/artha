import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../core/format.dart';
import '../../core/models/category_model.dart';
import '../../core/models/month_totals.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_error.dart';
import '../transactions/import_sms.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sel = ref.watch(selectedMonthProvider);
    final income = ref.watch(monthlyIncomeProvider);
    final spent = ref.watch(monthlySpentProvider);
    final cats = ref.watch(categoryTotalsProvider);
    final trend = ref.watch(trend6Provider);
    final isNew = ref.watch(hasPaymentsProvider).valueOrNull == false;
    final now = ref.watch(clockProvider)();
    final isCurrentMonth = sel.month == now.month && sel.year == now.year;
    void show(DateTime month) =>
        ref.read(selectedMonthProvider.notifier).state = month;
    void refresh() => ref.read(transactionActionsProvider).refresh();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Artha'),
        actions: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                icon: const Icon(Icons.chevron_left, size: 20),
                onPressed: () => show(DateTime(sel.year, sel.month - 1)),
              ),
              GestureDetector(
                onTap: () => show(now),
                child: Text(
                  DateFormat('MMM yyyy').format(sel),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isCurrentMonth
                        ? AppColors.purple
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                icon: Icon(Icons.chevron_right,
                    size: 20,
                    color: isCurrentMonth
                        ? AppColors.textMuted
                        : AppColors.textSecondary),
                onPressed: isCurrentMonth
                    ? null
                    : () => show(DateTime(sel.year, sel.month + 1)),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => refresh(),
        color: AppColors.purple,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            // Income / Spent / Saved summary cards
            income.when(
              data: (inc) => spent.when(
                data: (sp) =>
                    _SummaryRow(income: inc, spent: sp, saved: inc - sp),
                loading: () => const _SummaryLoading(),
                error: (_, __) => const SizedBox(),
              ),
              loading: () => const _SummaryLoading(),
              error: (_, __) => const SizedBox(),
            ),

            const SizedBox(height: 16),

            // Category breakdown card
            cats.when(
              data: (data) => data.isNotEmpty
                  ? _CategoryCard(totals: data)
                  : isNew
                      ? const _EmptyState()
                      : _NothingSpent(month: sel),
              loading: () => const _CardSkeleton(height: 280),
              error: (_, __) => LoadError(onRetry: refresh),
            ),

            const SizedBox(height: 12),

            // 6-month trend chart
            trend.when(
              data: (data) => _TrendCard(data: data),
              loading: () => const _CardSkeleton(height: 180),
              error: (_, __) => const SizedBox(),
            ),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final double income, spent, saved;
  const _SummaryRow(
      {required this.income, required this.spent, required this.saved});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _SummaryTile(
            label: 'Income',
            amount: income,
            color: AppColors.income,
            icon: Icons.south_west_rounded),
        const SizedBox(width: 10),
        _SummaryTile(
            label: 'Spent',
            amount: spent,
            color: AppColors.expense,
            icon: Icons.north_east_rounded),
        const SizedBox(width: 10),
        _SummaryTile(
            label: 'Saved',
            amount: saved,
            color: saved < 0 ? AppColors.expense : AppColors.saving,
            icon: Icons.savings_outlined),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final IconData icon;
  const _SummaryTile(
      {required this.label,
      required this.amount,
      required this.color,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.15), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500)),
              ),
            ]),
            const SizedBox(height: 8),
            Text(
              compactRupees(amount),
              style: TextStyle(
                  color: color, fontSize: 15, fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryLoading extends StatelessWidget {
  const _SummaryLoading();
  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(
          3,
          (_) => Expanded(
                child: Container(
                  height: 80,
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              )),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final Map<String, double> totals;
  const _CategoryCard({required this.totals});

  @override
  Widget build(BuildContext context) {
    final total = totals.values.fold(0.0, (a, b) => a + b);
    final entries = totals.entries.toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Where it went',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 16),

            // One bar, each category as wide as its share
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Row(
                children: [
                  for (final e in entries)
                    Expanded(
                      flex: max(1, (e.value / total * 1000).round()),
                      child: Container(
                          height: 10, color: CategoryModel.byName(e.key).color),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Legend rows
            ...entries.map((e) {
              final color = CategoryModel.byName(e.key).color;
              final pct = e.value / total * 100;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration:
                          BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(e.key,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13)),
                    ),
                    Text(pct < 1 ? '<1%' : '${pct.toStringAsFixed(0)}%',
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 12)),
                    const SizedBox(width: 12),
                    Text(
                      rupees(e.value),
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _TrendCard extends StatelessWidget {
  final List<MonthTotals> data;
  const _TrendCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxY = data.expand((m) => [m.income, m.spent]).fold<double>(0, max);
    if (maxY == 0) return const SizedBox();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Expanded(
                  child: Text('6-Month Trend',
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
                _Dot(color: AppColors.income, label: 'Income'),
                SizedBox(width: 12),
                _Dot(color: AppColors.expense, label: 'Spent'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 130,
              child: BarChart(BarChartData(
                maxY: maxY * 1.2,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    tooltipBgColor: AppColors.surface,
                    getTooltipItem: (_, __, rod, ___) => BarTooltipItem(
                        rupees(rod.toY), TextStyle(color: rod.color)),
                  ),
                ),
                barGroups: data.asMap().entries.map((e) {
                  return BarChartGroupData(x: e.key, barRods: [
                    BarChartRodData(
                        toY: e.value.income,
                        color: AppColors.income,
                        width: 7,
                        borderRadius: BorderRadius.circular(4)),
                    BarChartRodData(
                        toY: e.value.spent,
                        color: AppColors.expense,
                        width: 7,
                        borderRadius: BorderRadius.circular(4)),
                  ]);
                }).toList(),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) => Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          DateFormat('MMM').format(data[v.toInt()].month),
                          style: const TextStyle(
                              fontSize: 10, color: AppColors.textMuted),
                        ),
                      ),
                    ),
                  ),
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
              )),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  final String label;
  const _Dot({required this.color, required this.label});
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 4),
      Text(label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
    ]);
  }
}

/// For a phone without any payments yet
class _EmptyState extends ConsumerWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final importing = ref.watch(isImportingProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const Text('👋', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            const Text('Welcome to Artha',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
              'Artha finds the payments in the SMS from your bank.\n'
              'It reads them on this phone, and only when you tap here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: importing ? null : () => importSms(context, ref),
              icon: const Icon(Icons.sms_outlined, size: 18),
              label: Text(importing ? 'Reading…' : 'Import from SMS'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NothingSpent extends StatelessWidget {
  final DateTime month;
  const _NothingSpent({required this.month});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text('Nothing spent in ${DateFormat('MMMM yyyy').format(month)}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary)),
      ),
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  final double height;
  const _CardSkeleton({required this.height});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}
