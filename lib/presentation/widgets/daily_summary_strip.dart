import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Bugün veya Geçmiş ekranında seçilen zaman diliminin Gelir / Gider / Net
/// özetini kompakt ve okunaklı şekilde gösteren kart.
class DailySummaryStrip extends ConsumerWidget {
  final String headerLabel;
  final List<TransactionEntity> transactions;

  const DailySummaryStrip({
    super.key,
    required this.headerLabel,
    required this.transactions,
  });

  static final NumberFormat _currencyFormatter =
      NumberFormat.currency(locale: 'tr_TR', symbol: '\u20ba');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final income = getTotalIncome(transactions);
    final expense = getTotalExpense(transactions);
    final net = getNetBalance(transactions);

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    headerLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${transactions.length} ${'transaction_count'.tr(ref)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MetricColumn(
                    label: 'income'.tr(ref),
                    value: _currencyFormatter.format(income),
                    color: AppTheme.incomeColor,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
                Expanded(
                  child: _MetricColumn(
                    label: 'expense'.tr(ref),
                    value: _currencyFormatter.format(expense),
                    color: AppTheme.expenseColor,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
                Expanded(
                  child: _MetricColumn(
                    label: 'pdf_net'.tr(ref),
                    value: _currencyFormatter.format(net),
                    color:
                        net >= 0 ? AppTheme.incomeColor : AppTheme.expenseColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricColumn({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
