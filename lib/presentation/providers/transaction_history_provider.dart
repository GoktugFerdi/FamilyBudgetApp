import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/current_day_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum HistoryViewMode { singleDay, entireMonth }

class HistoryFilterState {
  final DateTime selectedDate;
  final DateTime focusedMonth;
  final HistoryViewMode viewMode;
  final String searchQuery;
  final TransactionType? categoryFilter;

  const HistoryFilterState({
    required this.selectedDate,
    required this.focusedMonth,
    this.viewMode = HistoryViewMode.singleDay,
    this.searchQuery = '',
    this.categoryFilter,
  });

  bool get isSearching => searchQuery.trim().isNotEmpty;

  HistoryFilterState copyWith({
    DateTime? selectedDate,
    DateTime? focusedMonth,
    HistoryViewMode? viewMode,
    String? searchQuery,
    TransactionType? categoryFilter,
    bool clearCategory = false,
  }) {
    return HistoryFilterState(
      selectedDate: selectedDate ?? this.selectedDate,
      focusedMonth: focusedMonth ?? this.focusedMonth,
      viewMode: viewMode ?? this.viewMode,
      searchQuery: searchQuery ?? this.searchQuery,
      categoryFilter:
          clearCategory ? null : (categoryFilter ?? this.categoryFilter),
    );
  }
}

class HistoryFilterNotifier extends StateNotifier<HistoryFilterState> {
  HistoryFilterNotifier(DateTime initialDay)
      : super(
          HistoryFilterState(
            selectedDate: normalizeCalendarDay(initialDay),
            focusedMonth: DateTime(initialDay.year, initialDay.month, 1),
          ),
        );

  void selectDate(DateTime date) {
    final normalized = normalizeCalendarDay(date);
    state = state.copyWith(
      selectedDate: normalized,
      focusedMonth: DateTime(normalized.year, normalized.month, 1),
      viewMode: HistoryViewMode.singleDay,
    );
  }

  void changeMonth(int deltaMonths) {
    final nextMonth = DateTime(
      state.focusedMonth.year,
      state.focusedMonth.month + deltaMonths,
      1,
    );
    state = state.copyWith(focusedMonth: nextMonth);
  }

  void setFocusedMonth(DateTime month) {
    state = state.copyWith(focusedMonth: DateTime(month.year, month.month, 1));
  }

  void goToToday(DateTime today) {
    final normalized = normalizeCalendarDay(today);
    state = state.copyWith(
      selectedDate: normalized,
      focusedMonth: DateTime(normalized.year, normalized.month, 1),
      viewMode: HistoryViewMode.singleDay,
    );
  }

  void setViewMode(HistoryViewMode mode) {
    state = state.copyWith(viewMode: mode);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setCategoryFilter(TransactionType? type) {
    if (type == null || state.categoryFilter == type) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(categoryFilter: type);
    }
  }

  void resetAll(DateTime today) {
    final normalized = normalizeCalendarDay(today);
    state = HistoryFilterState(
      selectedDate: normalized,
      focusedMonth: DateTime(normalized.year, normalized.month, 1),
    );
  }
}

final historyFilterProvider =
    StateNotifierProvider<HistoryFilterNotifier, HistoryFilterState>((ref) {
  final today = ref.read(currentDayProvider);
  return HistoryFilterNotifier(today);
});

/// Odaklanılan ayda hangi günlerde hangi işlem türlerinin bulunduğunu döner.
/// Takvim hücrelerindeki renkli aktivite noktalarını besler.
final historyMonthActiveDaysProvider =
    Provider<Map<int, Set<TransactionType>>>((ref) {
  final asyncTransactions = ref.watch(transactionProvider);
  final focusedMonth =
      ref.watch(historyFilterProvider.select((s) => s.focusedMonth));

  final transactions = asyncTransactions.valueOrNull;
  if (transactions == null || transactions.isEmpty) return const {};

  final result = <int, Set<TransactionType>>{};
  for (final txn in transactions) {
    if (txn.date.year == focusedMonth.year &&
        txn.date.month == focusedMonth.month) {
      result.putIfAbsent(txn.date.day, () => <TransactionType>{}).add(txn.type);
    }
  }
  return result;
});

/// Geçmiş İşlemler ekranının filtrelenmiş listesi.
/// - Arama metni doluysa: tüm geçmiş kayıtlar içinde arar (gün/ay sınırına takılmaz).
/// - Tek gün modundaysa: yalnızca [HistoryFilterState.selectedDate] gününü döner.
/// - Tüm ay modundaysa: [HistoryFilterState.focusedMonth] ayının tamamını döner.
final historyTransactionsProvider =
    Provider<AsyncValue<List<TransactionEntity>>>((ref) {
  final asyncTransactions = ref.watch(transactionProvider);
  final filter = ref.watch(historyFilterProvider);

  return asyncTransactions.whenData((transactions) {
    final query = filter.searchQuery.trim().toLowerCase();

    final filtered = transactions.where((txn) {
      // Kategori filtresi
      if (filter.categoryFilter != null && txn.type != filter.categoryFilter) {
        return false;
      }

      // Arama modu aktifse tüm geçmişte başlık / açıklama / kişi adına göre ara
      if (query.isNotEmpty) {
        final inTitle = txn.title.toLowerCase().contains(query);
        final inDesc =
            (txn.description ?? '').toLowerCase().contains(query);
        final inCreator =
            (txn.creatorName ?? '').toLowerCase().contains(query);
        return inTitle || inDesc || inCreator;
      }

      // Zaman kapsamı
      return switch (filter.viewMode) {
        HistoryViewMode.singleDay =>
          isSameCalendarDay(txn.date, filter.selectedDate),
        HistoryViewMode.entireMonth =>
          txn.date.year == filter.focusedMonth.year &&
              txn.date.month == filter.focusedMonth.month,
      };
    }).toList();

    filtered.sort((a, b) => b.date.compareTo(a.date));
    return filtered;
  });
});
