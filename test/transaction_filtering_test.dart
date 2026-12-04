import 'package:family_budget_app/data/repositories/transaction_repository.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/current_day_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_history_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTransactionNotifier extends TransactionNotifier {
  _FakeTransactionNotifier(List<TransactionEntity> initial)
      : super(_NoopTransactionRepository()) {
    state = AsyncValue.data(initial);
  }

  @override
  Future<void> loadTransactions() async {}
}

class _NoopTransactionRepository implements TransactionRepository {
  @override
  String get activePlan => 'personal';

  @override
  String? get familyId => null;

  @override
  String? get userId => 'test-user';

  @override
  Future<List<TransactionEntity>> getAllTransactions() async => const [];

  @override
  Future<int> insert(TransactionEntity transaction) async => 0;

  @override
  Future<int> delete(int id, {String? requestingUserId}) async => id;

  @override
  Future<int> update(
    TransactionEntity transaction, {
    String? requestingUserId,
  }) async =>
      transaction.id ?? 0;
}

void main() {
  final sampleToday = DateTime(2026, 12, 4);

  final sampleTransactions = <TransactionEntity>[
    TransactionEntity(
      id: 1,
      title: 'Sabah Kahvesi',
      amount: 120,
      date: DateTime(2026, 12, 4, 9, 30),
      type: TransactionType.expense,
    ),
    TransactionEntity(
      id: 2,
      title: 'Freelance Ödeme',
      amount: 5000,
      date: DateTime(2026, 12, 4, 11, 0),
      type: TransactionType.income,
    ),
    TransactionEntity(
      id: 3,
      title: 'Dünkü Market',
      amount: 850,
      date: DateTime(2026, 12, 3, 18, 15),
      type: TransactionType.expense,
    ),
    TransactionEntity(
      id: 4,
      title: 'Spor Ayakkabı',
      amount: 3200,
      date: DateTime(2026, 11, 14, 15, 45),
      type: TransactionType.expense,
    ),
    TransactionEntity(
      id: 5,
      title: 'Kasım Maaş',
      amount: 45000,
      date: DateTime(2026, 11, 1, 10, 0),
      type: TransactionType.income,
    ),
  ];

  ProviderContainer createContainer({DateTime? now}) {
    final fixedNow = now ?? DateTime(2026, 12, 4, 12, 0);
    return ProviderContainer(
      overrides: [
        currentDayProvider.overrideWith(
          (ref) => CurrentDayNotifier(nowProvider: () => fixedNow),
        ),
        transactionProvider.overrideWith(
          (ref) => _FakeTransactionNotifier(sampleTransactions),
        ),
      ],
    );
  }

  group('Bugün Akışı & Otomatik Gün Geçişi', () {
    test('todayTransactionsProvider yalnızca bugünün işlemlerini döndürür', () {
      final container = createContainer();
      addTearDown(container.dispose);

      final todayItems = container.read(todayTransactionsProvider).value!;
      expect(todayItems.map((e) => e.id), [1, 2]);
    });

    test('Ertesi güne geçildiğinde önceki günün işlemleri otomatik gizlenir', () {
      final container = createContainer();
      addTearDown(container.dispose);

      expect(container.read(todayTransactionsProvider).value!.length, 2);

      // Gece yarısı ertesi güne (5 Aralık 2026) geçişi simüle et
      container
          .read(currentDayProvider.notifier)
          .setDayForTesting(DateTime(2026, 12, 5));

      expect(container.read(todayTransactionsProvider).value, isEmpty);
    });

    test('Bugün ekranı kategori filtresi Dashboard verisini etkilemez', () {
      final container = createContainer();
      addTearDown(container.dispose);

      // Bugün ekranında yalnızca gider filtreleniyor
      container.read(todayCategoryFilterProvider.notifier).state =
          TransactionType.expense;

      final todayFiltered = container.read(todayTransactionsProvider).value!;
      expect(todayFiltered.map((e) => e.id), [1]);

      // Bugünün genel özeti tüm bugünkü kayıtları korur
      final todayAll = container.read(todayAllTransactionsProvider).value!;
      expect(todayAll.map((e) => e.id), [1, 2]);

      // Dashboard aylık görünümde hem gelir hem gideri görmeye devam eder
      final dashboardItems =
          container.read(dashboardTransactionsProvider).value!;
      expect(dashboardItems.map((e) => e.id), [1, 2, 3]);
    });
  });

  group('Geçmiş İşlemler (Takvim, Ay Modu & Arama)', () {
    test('1 ay önceki bir gün seçildiğinde o günün işlemleri listelenir', () {
      final container = createContainer();
      addTearDown(container.dispose);

      container
          .read(historyFilterProvider.notifier)
          .selectDate(DateTime(2026, 11, 14));

      final items = container.read(historyTransactionsProvider).value!;
      expect(items.length, 1);
      expect(items.first.title, 'Spor Ayakkabı');
    });

    test('historyMonthActiveDaysProvider odaklanılan aydaki noktalı günleri doğru döner', () {
      final container = createContainer();
      addTearDown(container.dispose);

      // Kasım 2026'ya geç
      container.read(historyFilterProvider.notifier).changeMonth(-1);

      final activeDays = container.read(historyMonthActiveDaysProvider);
      expect(activeDays.keys.toSet(), {1, 14});
      expect(activeDays[1], {TransactionType.income});
      expect(activeDays[14], {TransactionType.expense});
    });

    test('Tüm Ay modu odaklanılan ayın tüm işlemlerini tarih sırasıyla döner', () {
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(historyFilterProvider.notifier);
      notifier.changeMonth(-1); // Kasım 2026
      notifier.setViewMode(HistoryViewMode.entireMonth);

      final items = container.read(historyTransactionsProvider).value!;
      expect(items.map((e) => e.id), [4, 5]);
    });

    test('Arama modu seçili günden bağımsız olarak tüm geçmişte arar', () {
      final container = createContainer();
      addTearDown(container.dispose);

      // Takvim Aralık 2026'da olmasına rağmen Kasım'daki "ayakkabı" bulunur
      expect(
        container.read(historyFilterProvider).selectedDate,
        sampleToday,
      );

      container.read(historyFilterProvider.notifier).setSearchQuery('ayakkabı');

      final items = container.read(historyTransactionsProvider).value!;
      expect(items.length, 1);
      expect(items.first.id, 4);
    });
  });
}
