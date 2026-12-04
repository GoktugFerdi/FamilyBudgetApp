import 'package:family_budget_app/data/repositories/transaction_repository.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/auth_provider.dart';
import 'package:family_budget_app/presentation/providers/current_day_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ─── Filtre Provider'ları ────────────────────────────────────────────────────

enum TimeFilter { daily, weekly, monthly, yearly }

/// Dashboard zaman filtresi — varsayılan: bu ay
final timeFilterProvider = StateProvider<TimeFilter>((ref) => TimeFilter.monthly);

/// Genel kategori filtresi (geriye dönük uyumluluk)
final categoryFilterProvider = StateProvider<TransactionType?>((ref) => null);

/// Bugün ekranı için izole kategori filtresi — null = tümü
final todayCategoryFilterProvider = StateProvider<TransactionType?>((ref) => null);

// ─── Ana Provider ────────────────────────────────────────────────────────────

final transactionProvider =
    StateNotifierProvider<TransactionNotifier, AsyncValue<List<TransactionEntity>>>(
  (ref) {
    final repository = ref.watch(transactionRepositoryProvider);
    final userId = ref.watch(authProvider).userId;
    return TransactionNotifier(repository, userId: userId);
  },
);

// ─── Dashboard İçin İzole Provider ───────────────────────────────────────────

/// Yalnızca Dashboard (Özet) ekranı tarafından kullanılan zaman filtreli işlemler.
/// Bugün veya Geçmiş ekranlarındaki kategori filtrelerinden etkilenmez.
final dashboardTransactionsProvider =
    Provider<AsyncValue<List<TransactionEntity>>>((ref) {
  final asyncTransactions = ref.watch(transactionProvider);
  final timeFilter = ref.watch(timeFilterProvider);
  final today = ref.watch(currentDayProvider);

  return asyncTransactions.whenData((transactions) {
    return transactions.where((t) {
      return switch (timeFilter) {
        TimeFilter.daily => isSameCalendarDay(t.date, today),
        TimeFilter.weekly => () {
            final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
            final start = normalizeCalendarDay(startOfWeek);
            final end = start.add(const Duration(days: 7));
            return !t.date.isBefore(start) && t.date.isBefore(end);
          }(),
        TimeFilter.monthly =>
          t.date.year == today.year && t.date.month == today.month,
        TimeFilter.yearly => t.date.year == today.year,
      };
    }).toList();
  });
});

// ─── Bugün Ekranı Provider'ları ──────────────────────────────────────────────

/// Bugünün tüm işlemleri (kategori filtresiz — günlük özet kartı için).
final todayAllTransactionsProvider =
    Provider<AsyncValue<List<TransactionEntity>>>((ref) {
  final asyncTransactions = ref.watch(transactionProvider);
  final today = ref.watch(currentDayProvider);

  return asyncTransactions.whenData((transactions) {
    return transactions
        .where((t) => isSameCalendarDay(t.date, today))
        .toList();
  });
});

/// Bugünün kategori filtresi uygulanmış işlemleri (İşlemler ekranı listesi).
final todayTransactionsProvider =
    Provider<AsyncValue<List<TransactionEntity>>>((ref) {
  final asyncToday = ref.watch(todayAllTransactionsProvider);
  final categoryFilter = ref.watch(todayCategoryFilterProvider);

  return asyncToday.whenData((transactions) {
    if (categoryFilter == null) return transactions;
    return transactions.where((t) => t.type == categoryFilter).toList();
  });
});

// ─── Filtrelenmiş Veri Provider'ı (Geriye Dönük Uyumluluk) ───────────────────

/// Zaman + kategori filtresi uygulanmış işlemler.
/// Ek Firestore sorgusu yapılmaz — bellekte filtreleme.
final filteredTransactionsProvider =
    Provider<AsyncValue<List<TransactionEntity>>>((ref) {
  final asyncTransactions = ref.watch(dashboardTransactionsProvider);
  final categoryFilter = ref.watch(categoryFilterProvider);

  return asyncTransactions.whenData((transactions) {
    if (categoryFilter == null) return transactions;
    return transactions.where((t) => t.type == categoryFilter).toList();
  });
});

// ─── Notifier ────────────────────────────────────────────────────────────────

class TransactionNotifier
    extends StateNotifier<AsyncValue<List<TransactionEntity>>> {
  final TransactionRepository _repository;
  final String? userId;

  TransactionNotifier(this._repository, {this.userId})
      : super(const AsyncValue.loading()) {
    loadTransactions();
  }

  Future<void> loadTransactions() async {
    if (_repository.userId == null && _repository.familyId == null) {
      if (mounted) state = const AsyncValue.data([]);
      return;
    }
    try {
      final transactions = await _repository.getAllTransactions();
      if (mounted) state = AsyncValue.data(transactions);
    } catch (e, st) {
      if (mounted) state = AsyncValue.error(e, st);
    }
  }

  Future<void> addTransaction(TransactionEntity transaction) async {
    await _repository.insert(transaction);
    await loadTransactions();
  }

  /// Sahiplik kontrolü ile sil. Yetki yoksa (-1) UI snackbar gösterir.
  Future<bool> deleteTransaction(int id) async {
    final result = await _repository.delete(id, requestingUserId: userId);
    if (result == -1) return false; // Yetki yok
    await loadTransactions();
    return true;
  }

  /// Sahiplik kontrolü ile güncelle.
  Future<bool> updateTransaction(TransactionEntity transaction) async {
    final result =
        await _repository.update(transaction, requestingUserId: userId);
    if (result == -1) return false; // Yetki yok
    await loadTransactions();
    return true;
  }
}

// ─── Yardımcı Hesaplama Fonksiyonları ────────────────────────────────────────

double getTotalIncome(List<TransactionEntity> transactions) =>
    transactions
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (sum, item) => sum + item.amount);

double getTotalExpense(List<TransactionEntity> transactions) =>
    transactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (sum, item) => sum + item.amount);

double getTotalDebt(List<TransactionEntity> transactions) =>
    transactions
        .where((t) => t.type == TransactionType.debt)
        .fold(0.0, (sum, item) => sum + item.amount);

double getTotalInvestment(List<TransactionEntity> transactions) =>
    transactions
        .where((t) => t.type == TransactionType.investment)
        .fold(0.0, (sum, item) => sum + item.amount);

double getNetBalance(List<TransactionEntity> transactions) =>
    getTotalIncome(transactions) -
    getTotalExpense(transactions) -
    getTotalDebt(transactions) -
    getTotalInvestment(transactions);
