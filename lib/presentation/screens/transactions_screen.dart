import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/core/utils/app_motion.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/current_day_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:family_budget_app/presentation/screens/transaction_history_screen.dart';
import 'package:family_budget_app/presentation/widgets/animated_receipt_scanner.dart';
import 'package:family_budget_app/presentation/widgets/daily_summary_strip.dart';
import 'package:family_budget_app/presentation/widgets/history_calendar_card.dart';
import 'package:family_budget_app/presentation/widgets/login_wall_bottom_sheet.dart';
import 'package:family_budget_app/presentation/widgets/receipt_review_sheet.dart';
import 'package:family_budget_app/presentation/widgets/transaction_card.dart';
import 'package:family_budget_app/presentation/widgets/transaction_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  void _openHistory({DateTime? initialDate}) {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      SlideFadePageRoute(
        builder: (context) =>
            TransactionHistoryScreen(initialDate: initialDate),
      ),
    );
  }

  void _handleTransactionSaved(DateTime savedDate) {
    if (!mounted) return;
    final today = ref.read(currentDayProvider);
    if (!isSameCalendarDay(savedDate, today)) {
      final formattedDate = DateFormat('dd.MM.yyyy').format(savedDate);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$formattedDate ${'saved_to_history_msg'.tr(ref)}'),
          action: SnackBarAction(
            label: 'view'.tr(ref),
            onPressed: () => _openHistory(initialDate: savedDate),
          ),
        ),
      );
    }
  }

  void _openTransactionForm({TransactionEntity? existingTransaction}) {
    showTransactionFormSheet(
      context,
      ref,
      existingTransaction: existingTransaction,
      onSaved: _handleTransactionSaved,
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(currentDayProvider);
    final todayAllAsync = ref.watch(todayAllTransactionsProvider);
    final todayFilteredAsync = ref.watch(todayTransactionsProvider);
    final selectedCategory = ref.watch(todayCategoryFilterProvider);
    final theme = Theme.of(context);

    final todayLabel = '${formatLocalizedDay(ref, today)} · ${'today'.tr(ref)}';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: todayFilteredAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('${'error'.tr(ref)} $err')),
        data: (transactions) {
          final allTodayTransactions =
              todayAllAsync.valueOrNull ?? transactions;

          return RefreshIndicator(
            onRefresh: () async {
              ref.read(currentDayProvider.notifier).refreshIfNeeded();
              await ref.read(transactionProvider.notifier).loadTransactions();
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // ── Tek Satırlı Temiz Bölüm Başlığı (Çift AppBar Yok) ──────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 16, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'today_transactions'.tr(ref),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _openHistory(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.hairlineBorder(context),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.history_rounded,
                                  size: 16,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'past_transactions'.tr(ref),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Bugünün Özeti ──────────────────────────────────────────
                SliverToBoxAdapter(
                  child: DailySummaryStrip(
                    headerLabel: todayLabel,
                    transactions: allTodayTransactions,
                  ),
                ),

                // ── Hızlı Kategori Filtresi ────────────────────────────────
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 46,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            showCheckmark: false,
                            label: Text('all'.tr(ref)),
                            selected: selectedCategory == null,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              ref
                                      .read(
                                        todayCategoryFilterProvider.notifier,
                                      )
                                      .state =
                                  null;
                            },
                          ),
                        ),
                        ...TransactionType.values.map((type) {
                          final visuals = transactionTypeVisuals(type);
                          final isSelected = selectedCategory == type;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              showCheckmark: false,
                              avatar: Icon(
                                visuals.icon,
                                size: 15,
                                color: visuals.color,
                              ),
                              label: Text(transactionTypeLabel(ref, type)),
                              selected: isSelected,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(todayCategoryFilterProvider.notifier)
                                    .state = isSelected
                                    ? null
                                    : type;
                              },
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),

                // ── Bugünün İşlem Listesi veya Akıllı Boş Durum ────────────
                if (transactions.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 28,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Icon(
                              Icons.wb_sunny_outlined,
                              size: 32,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            selectedCategory == null
                                ? 'no_transactions_today'.tr(ref)
                                : 'no_transactions'.tr(ref),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'no_transactions_today_sub'.tr(ref),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 20),
                          OutlinedButton.icon(
                            onPressed: () => _openHistory(),
                            icon: const Icon(Icons.history_rounded, size: 18),
                            label: Text('browse_past_transactions'.tr(ref)),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.only(top: 4, bottom: 132),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final item = transactions[index];
                        return StaggeredEntrance(
                          index: index,
                          child: TransactionCard(
                            item: item,
                            showTimeOnly: true,
                            onEdit: () =>
                                _openTransactionForm(existingTransaction: item),
                          ),
                        );
                      }, childCount: transactions.length),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: 'scan_receipt_fab',
            backgroundColor: theme.colorScheme.surface,
            foregroundColor: theme.colorScheme.onSurface,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppTheme.hairlineBorder(context)),
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              checkGuestAndProceed(
                context,
                ref,
                () => showReceiptScannerFlow(
                  context,
                  ref,
                  onSaved: _handleTransactionSaved,
                ),
              );
            },
            icon: AnimatedReceiptScannerIcon(
              size: 21,
              color: theme.colorScheme.primary,
            ),
            label: Text(
              'scan_receipt'.tr(ref),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: 'add_transaction_fab',
            tooltip: 'add_transaction'.tr(ref),
            onPressed: () {
              HapticFeedback.lightImpact();
              checkGuestAndProceed(context, ref, () => _openTransactionForm());
            },
            child: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}
