import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/core/utils/app_motion.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/auth_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:family_budget_app/presentation/widgets/login_wall_bottom_sheet.dart';
import 'package:family_budget_app/presentation/widgets/transaction_detail_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
        icon: Icons.south_west_rounded,
      ),
    TransactionType.expense => (
        color: AppTheme.expenseColor,
        icon: Icons.north_east_rounded,
      ),
    TransactionType.debt => (
        color: AppTheme.debtColor,
        icon: Icons.credit_card_off_rounded,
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
    final hasReceiptDetails = (item.description ?? '').trim().isNotEmpty;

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

    final sign = item.type == TransactionType.income ? '+' : '-';
    final formattedAmount = '$sign${_currencyFormatter.format(item.amount)}';

    return Dismissible(
      key: Key('txn_${item.id ?? item.hashCode}'),
      direction:
          canEdit ? DismissDirection.endToStart : DismissDirection.none,
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color: AppTheme.expenseColor,
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        HapticFeedback.mediumImpact();
        if (item.id == null) return false;
        final ok = await ref
            .read(transactionProvider.notifier)
            .deleteTransaction(item.id!);
        if (!ok && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('no_permission'.tr(ref)),
              backgroundColor: AppTheme.expenseColor,
            ),
          );
        }
        return ok;
      },
      child: TactileScale(
        onTap: () {
          HapticFeedback.selectionClick();
          showTransactionDetailSheet(
            context,
            ref,
            item: item,
            onEdit: onEdit,
          );
        },
        onLongPress: canEdit
            ? () {
                HapticFeedback.lightImpact();
                checkGuestAndProceed(context, ref, onEdit);
              }
            : null,
        child: Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppTheme.hairlineBorder(context)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                // ── İnce Dikey Semantik Vurgu Çizgisi (Editoryal Stil) ────
                Container(
                  width: 3.5,
                  height: 36,
                  decoration: BoxDecoration(
                    color: visuals.color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 12),

                // ── Başlık + Alt Bilgi ────────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.15,
                              ),
                            ),
                          ),
                          if (hasReceiptDetails) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.receipt_long_rounded,
                              size: 14,
                              color: theme.colorScheme.primary,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                      if (activePlan == 'family' && item.creatorName != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.person_outline_rounded,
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
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              if (!canEdit) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 12,
                                  color: theme.colorScheme.outline,
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // ── Hizalı (Tabular) Tutar + Düzenle ──────────────────────
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formattedAmount,
                      style: AppTheme.tabularStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: visuals.color,
                      ),
                    ),
                    if (canEdit)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => checkGuestAndProceed(context, ref, onEdit),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            child: Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.65),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
