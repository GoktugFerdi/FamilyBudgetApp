import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/auth_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:family_budget_app/presentation/widgets/login_wall_bottom_sheet.dart';
import 'package:family_budget_app/presentation/widgets/transaction_detail_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Kullanıcının ilgili işlemi düzenleyip silebileceğini döner.
bool canModifyTransaction(WidgetRef ref, TransactionEntity item) {
  final auth = ref.read(authProvider);
  if (auth.activePlan != 'family') return true;
  if (item.createdBy == null) return true;
  return item.createdBy == auth.userId;
}

/// İşlem türüne göre tema rengi ve ikonunu döner.
({Color color, IconData icon}) transactionTypeVisuals(TransactionType type) {
  return switch (type) {
    TransactionType.income => (
        color: AppTheme.incomeColor,
        icon: Icons.arrow_upward_rounded,
      ),
    TransactionType.expense => (
        color: AppTheme.expenseColor,
        icon: Icons.arrow_downward_rounded,
      ),
    TransactionType.debt => (
        color: AppTheme.debtColor,
        icon: Icons.money_off_rounded,
      ),
    TransactionType.investment => (
        color: AppTheme.investmentColor,
        icon: Icons.trending_up_rounded,
      ),
  };
}

/// İşlem türü için çevrilmiş etiketi döner.
String transactionTypeLabel(WidgetRef ref, TransactionType type) {
  return switch (type) {
    TransactionType.income => 'income'.tr(ref),
    TransactionType.expense => 'expense'.tr(ref),
    TransactionType.debt => 'debt'.tr(ref),
    TransactionType.investment => 'investment'.tr(ref),
  };
}

class TransactionCard extends ConsumerWidget {
  final TransactionEntity item;
  final VoidCallback onEdit;
  final bool showTimeOnly;

  const TransactionCard({
    super.key,
    required this.item,
    required this.onEdit,
    this.showTimeOnly = false,
  });

  static final NumberFormat _currencyFormatter =
      NumberFormat.currency(locale: 'tr_TR', symbol: '\u20ba');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activePlan = ref.watch(authProvider).activePlan;
    final canEdit = canModifyTransaction(ref, item);
    final visuals = transactionTypeVisuals(item.type);
    final theme = Theme.of(context);

    final hasExplicitTime = item.date.hour != 0 || item.date.minute != 0;
    final typeText = transactionTypeLabel(ref, item.type);
    final String subtitleText;
    if (showTimeOnly) {
      subtitleText = hasExplicitTime
          ? '${DateFormat('HH:mm').format(item.date)} · $typeText'
          : typeText;
    } else {
      final datePart = hasExplicitTime
          ? DateFormat('dd.MM.yyyy HH:mm').format(item.date)
          : DateFormat('dd.MM.yyyy').format(item.date);
      subtitleText = '$datePart · $typeText';
    }

    return Dismissible(
      key: Key('txn_${item.id ?? item.hashCode}'),
      direction:
          canEdit ? DismissDirection.endToStart : DismissDirection.none,
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.red.shade600,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        if (item.id == null) return false;
        final ok = await ref
            .read(transactionProvider.notifier)
            .deleteTransaction(item.id!);
        if (!ok && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('no_permission'.tr(ref)),
              backgroundColor: Colors.red,
            ),
          );
        }
        return ok;
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          onTap: () => showTransactionDetailSheet(
            context,
            ref,
            item: item,
            onEdit: onEdit,
          ),
          onLongPress: canEdit
              ? () => checkGuestAndProceed(context, ref, onEdit)
              : null,
          leading: CircleAvatar(
            backgroundColor: visuals.color.withValues(alpha: 0.16),
            child: Icon(visuals.icon, color: visuals.color, size: 22),
          ),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if ((item.description ?? '').trim().isNotEmpty) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.receipt_long_rounded,
                  size: 15,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 2),
              Text(
                subtitleText,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (activePlan == 'family' && item.creatorName != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.person,
                        size: 13,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          item.creatorName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (!canEdit) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.lock_outline,
                          size: 12,
                          color: theme.colorScheme.outline,
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _currencyFormatter.format(item.amount),
                style: TextStyle(
                  color: visuals.color,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              if (canEdit) ...[
                const SizedBox(width: 4),
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => checkGuestAndProceed(context, ref, onEdit),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
