import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Bugün veya Geçmiş ekranında seçilen zaman diliminin Gelir / Gider / Net
/// özetini rafine fintech tipografisiyle gösteren kart.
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
    final borderColor = AppTheme.hairlineBorder(context);
    final income = getTotalIncome(transactions);
    final expense = getTotalExpense(transactions);
    final net = getNetBalance(transactions);

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${transactions.length} ${'transaction_count'.tr(ref)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricColumn(
                    label: 'income'.tr(ref),
                    amount: income,
                    formatter: _currencyFormatter,
                    color: AppTheme.incomeColor,
                  ),
                ),
                Container(width: 1, height: 32, color: borderColor),
                Expanded(
                  child: _MetricColumn(
                    label: 'expense'.tr(ref),
                    amount: expense,
                    formatter: _currencyFormatter,
                    color: AppTheme.expenseColor,
                  ),
                ),
                Container(width: 1, height: 32, color: borderColor),
                Expanded(
                  child: _MetricColumn(
                    label: 'pdf_net'.tr(ref),
                    amount: net,
                    formatter: _currencyFormatter,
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
  final double amount;
  final NumberFormat formatter;
  final Color color;

  const _MetricColumn({
    required this.label,
    required this.amount,
    required this.formatter,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: amount),
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutQuart,
            builder: (context, val, _) {
              return FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatter.format(val),
                  style: AppTheme.tabularStyle(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
