import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/current_day_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_history_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:family_budget_app/presentation/widgets/daily_summary_strip.dart';
import 'package:family_budget_app/presentation/widgets/history_calendar_card.dart';
import 'package:family_budget_app/presentation/widgets/login_wall_bottom_sheet.dart';
import 'package:family_budget_app/presentation/widgets/transaction_card.dart';
import 'package:family_budget_app/presentation/widgets/transaction_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TransactionHistoryScreen extends ConsumerStatefulWidget {
  /// Belirli bir güne doğrudan odaklanmak için (ör. Bugün ekranındaki
  /// geçmiş tarihli kayıt SnackBar'ından tıklandığında).
  final DateTime? initialDate;

  const TransactionHistoryScreen({super.key, this.initialDate});

  @override
  ConsumerState<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState
    extends ConsumerState<TransactionHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchOpen = false;
  bool _isCalendarExpanded = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final today = ref.read(currentDayProvider);
      final notifier = ref.read(historyFilterProvider.notifier);
      notifier.resetAll(today);
      if (widget.initialDate != null) {
        notifier.selectDate(widget.initialDate!);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _jumpToDate(DateTime currentSelected) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: currentSelected,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      ref.read(historyFilterProvider.notifier).selectDate(picked);
    }
  }

  void _toggleSearch() {
    setState(() {
      _isSearchOpen = !_isSearchOpen;
      if (!_isSearchOpen) {
        _searchController.clear();
        ref.read(historyFilterProvider.notifier).setSearchQuery('');
      }
    });
  }

  String _formatHeaderForDay(DateTime date, DateTime today) {
    final base = formatLocalizedDay(ref, date);
    if (isSameCalendarDay(date, today)) {
      return '$base · ${'today'.tr(ref)}';
    }
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    if (isSameCalendarDay(date, yesterday)) {
      return '$base · ${'yesterday'.tr(ref)}';
    }
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(currentDayProvider);
    final filter = ref.watch(historyFilterProvider);
    final activeDays = ref.watch(historyMonthActiveDaysProvider);
    final transactionsAsync = ref.watch(historyTransactionsProvider);
    final theme = Theme.of(context);

    final String summaryHeader;
    if (filter.isSearching) {
      summaryHeader = 'search_results_all_time'.tr(ref);
    } else if (filter.viewMode == HistoryViewMode.entireMonth) {
      summaryHeader =
          '${localizedMonthName(ref, filter.focusedMonth.month)} ${filter.focusedMonth.year}';
    } else {
      summaryHeader = _formatHeaderForDay(filter.selectedDate, today);
    }

    return Scaffold(
      appBar: AppBar(
        title: _isSearchOpen
            ? TextField(
                controller: _searchController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'search_transactions_hint'.tr(ref),
                  border: InputBorder.none,
                ),
                onChanged: (val) =>
                    ref.read(historyFilterProvider.notifier).setSearchQuery(val),
              )
            : Text('past_transactions'.tr(ref)),
        actions: [
          if (!_isSearchOpen)
            IconButton(
              icon: Icon(
                _isCalendarExpanded
                    ? Icons.calendar_month
                    : Icons.calendar_month_outlined,
              ),
              tooltip: _isCalendarExpanded
                  ? 'hide_calendar'.tr(ref)
                  : 'show_calendar'.tr(ref),
              onPressed: () {
                setState(() => _isCalendarExpanded = !_isCalendarExpanded);
              },
            ),
          IconButton(
            icon: Icon(_isSearchOpen ? Icons.close : Icons.search_rounded),
            tooltip: 'search_transactions_hint'.tr(ref),
            onPressed: _toggleSearch,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.read(currentDayProvider.notifier).refreshIfNeeded();
          await ref.read(transactionProvider.notifier).loadTransactions();
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // ── Takvim & Görünüm Modu (Arama kapalıyken) ───────────────────
            if (!filter.isSearching)
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeInOut,
                      child: _isCalendarExpanded
                          ? HistoryCalendarCard(
                              focusedMonth: filter.focusedMonth,
                              selectedDate: filter.selectedDate,
                              today: today,
                              highlightSelectedDay:
                                  filter.viewMode == HistoryViewMode.singleDay,
                              activeDays: activeDays,
                              onDaySelected: (date) => ref
                                  .read(historyFilterProvider.notifier)
                                  .selectDate(date),
                              onMonthChanged: (delta) => ref
                                  .read(historyFilterProvider.notifier)
                                  .changeMonth(delta),
                              onJumpToDate: () =>
                                  _jumpToDate(filter.selectedDate),
                              onGoToToday: () => ref
                                  .read(historyFilterProvider.notifier)
                                  .goToToday(today),
                            )
                          : const SizedBox.shrink(),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: SegmentedButton<HistoryViewMode>(
                              showSelectedIcon: false,
                              segments: [
                                ButtonSegment(
                                  value: HistoryViewMode.singleDay,
                                  icon: const Icon(Icons.today_rounded, size: 16),
                                  label: Text('selected_day_mode'.tr(ref)),
                                ),
                                ButtonSegment(
                                  value: HistoryViewMode.entireMonth,
                                  icon: const Icon(
                                      Icons.date_range_rounded,
                                      size: 16),
                                  label: Text('entire_month_mode'.tr(ref)),
                                ),
                              ],
                              selected: {filter.viewMode},
                              onSelectionChanged: (sel) {
                                ref
                                    .read(historyFilterProvider.notifier)
                                    .setViewMode(sel.first);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // ── Hızlı Kategori Chipleri ────────────────────────────────────
            SliverToBoxAdapter(
              child: _HistoryCategoryBar(
                selected: filter.categoryFilter,
                onSelected: (type) => ref
                    .read(historyFilterProvider.notifier)
                    .setCategoryFilter(type),
              ),
            ),

            // ── Veri Durumu (Özet + Liste) ─────────────────────────────────
            ...transactionsAsync.when(
              loading: () => const [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (err, _) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text('${'error'.tr(ref)} $err')),
                ),
              ],
              data: (transactions) {
                final slivers = <Widget>[
                  SliverToBoxAdapter(
                    child: DailySummaryStrip(
                      headerLabel: summaryHeader,
                      transactions: transactions,
                    ),
                  ),
                ];

                if (transactions.isEmpty) {
                  final String emptyMsg;
                  if (filter.isSearching) {
                    emptyMsg = 'no_search_results'.tr(ref);
                  } else if (filter.viewMode == HistoryViewMode.entireMonth) {
                    emptyMsg = 'no_transactions_in_month'.tr(ref);
                  } else {
                    emptyMsg = 'no_transactions_on_date'.tr(ref);
                  }

                  slivers.add(
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 32, vertical: 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              filter.isSearching
                                  ? Icons.search_off_rounded
                                  : Icons.event_busy_rounded,
                              size: 56,
                              color: theme.colorScheme.outlineVariant,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              emptyMsg,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                  return slivers;
                }

                // Tek gün modunda düz liste; Tüm Ay veya Arama modunda gün başlıklarıyla gruplu liste
                final shouldGroupByDate = filter.isSearching ||
                    filter.viewMode == HistoryViewMode.entireMonth;

                if (!shouldGroupByDate) {
                  slivers.add(
                    SliverPadding(
                      padding: const EdgeInsets.only(bottom: 88),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final item = transactions[index];
                            return TransactionCard(
                              item: item,
                              showTimeOnly: true,
                              onEdit: () => showTransactionFormSheet(
                                context,
                                ref,
                                existingTransaction: item,
                              ),
                            );
                          },
                          childCount: transactions.length,
                        ),
                      ),
                    ),
                  );
                } else {
                  final entries = _buildGroupedEntries(transactions, today);
                  slivers.add(
                    SliverPadding(
                      padding: const EdgeInsets.only(bottom: 88),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final entry = entries[index];
                            if (entry is String) {
                              return Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(18, 12, 18, 4),
                                child: Text(
                                  entry,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              );
                            }
                            final item = entry as TransactionEntity;
                            return TransactionCard(
                              item: item,
                              showTimeOnly: true,
                              onEdit: () => showTransactionFormSheet(
                                context,
                                ref,
                                existingTransaction: item,
                              ),
                            );
                          },
                          childCount: entries.length,
                        ),
                      ),
                    ),
                  );
                }

                return slivers;
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'add_transaction'.tr(ref),
        onPressed: () => checkGuestAndProceed(
          context,
          ref,
          () => showTransactionFormSheet(
            context,
            ref,
            initialDate: filter.selectedDate,
            onSaved: (savedDate) {
              if (!mounted) return;
              ref.read(historyFilterProvider.notifier).selectDate(savedDate);
            },
          ),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }

  /// İşlemleri gün başlığı + işlem kartları şeklinde düzleştirilmiş liste hâline getirir.
  List<Object> _buildGroupedEntries(
    List<TransactionEntity> transactions,
    DateTime today,
  ) {
    final entries = <Object>[];
    DateTime? lastDay;
    for (final txn in transactions) {
      final day = normalizeCalendarDay(txn.date);
      if (lastDay == null || !isSameCalendarDay(day, lastDay)) {
        entries.add(_formatHeaderForDay(day, today));
        lastDay = day;
      }
      entries.add(txn);
    }
    return entries;
  }
}

class _HistoryCategoryBar extends ConsumerWidget {
  final TransactionType? selected;
  final ValueChanged<TransactionType?> onSelected;

  const _HistoryCategoryBar({
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('all'.tr(ref)),
              selected: selected == null,
              onSelected: (_) => onSelected(null),
            ),
          ),
          ...TransactionType.values.map((type) {
            final visuals = transactionTypeVisuals(type);
            final isSelected = selected == type;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(visuals.icon, size: 16, color: visuals.color),
                label: Text(transactionTypeLabel(ref, type)),
                selected: isSelected,
                onSelected: (_) => onSelected(isSelected ? null : type),
              ),
            );
          }),
        ],
      ),
    );
  }
}
