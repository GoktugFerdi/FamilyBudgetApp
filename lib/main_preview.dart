import 'package:family_budget_app/core/services/streak_reminder_service.dart';
import 'package:family_budget_app/data/repositories/transaction_repository.dart';
import 'package:family_budget_app/domain/entities/bank_debt.dart';
import 'package:family_budget_app/domain/entities/budget_limits.dart';
import 'package:family_budget_app/domain/entities/goal.dart';
import 'package:family_budget_app/domain/entities/streak_data.dart';
import 'package:family_budget_app/domain/entities/subscription.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/main.dart';
import 'package:family_budget_app/presentation/providers/auth_provider.dart';
import 'package:family_budget_app/presentation/providers/bank_debt_provider.dart';
import 'package:family_budget_app/presentation/providers/budget_limit_provider.dart';
import 'package:family_budget_app/presentation/providers/current_day_provider.dart';
import 'package:family_budget_app/presentation/providers/goal_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/streak_provider.dart';
import 'package:family_budget_app/presentation/providers/subscription_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Firebase bağlantısı olmadan Web / Masaüstü üzerinde v2.0.0 arayüzünü
/// gerçekçi örnek verilerle canlı test etmek için önizleme giriş noktası.
void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => _PreviewAuthNotifier()),
        transactionProvider.overrideWith(
          (ref) => _InMemoryTransactionNotifier(_seedTransactions()),
        ),
        bankDebtProvider.overrideWith((ref) => _EmptyBankDebtNotifier()),
        subscriptionProvider.overrideWith((ref) => _EmptySubscriptionNotifier()),
        goalProvider.overrideWith((ref) => _EmptyGoalNotifier()),
        budgetLimitProvider.overrideWith((ref) => _EmptyBudgetLimitNotifier()),
        streakProvider.overrideWith((ref) {
          final today = ref.read(currentDayProvider);
          final seededActive = {
            StreakEngine.dateKey(today.subtract(const Duration(days: 1))),
            StreakEngine.dateKey(today.subtract(const Duration(days: 2))),
            StreakEngine.dateKey(today.subtract(const Duration(days: 3))),
          };
          final seededNoSpend = {
            StreakEngine.dateKey(today.subtract(const Duration(days: 2))),
          };
          final notifier = StreakNotifier(
            userId: 'demo-user',
            reminderService: StreakReminderService(),
            getToday: () => ref.read(currentDayProvider),
            getLang: () => ref.read(languageProvider),
            enableCloudSync: false,
            initialState: StreakData(
              activeDateKeys: seededActive,
              noSpendDateKeys: seededNoSpend,
              longestStreak: 7,
              freezeResetMonth: StreakEngine.monthKey(today),
            ),
          );
          ref.listen<AsyncValue<List<TransactionEntity>>>(
            transactionProvider,
            (prev, next) {
              next.whenData(notifier.syncFromTransactions);
            },
            fireImmediately: true,
          );
          return notifier;
        }),
      ],
      child: const FamilyBudgetApp(),
    ),
  );
}

List<TransactionEntity> _seedTransactions() {
  final now = DateTime.now();
  DateTime atDay(int dayOffset, int hour, int minute) {
    final d = now.subtract(Duration(days: dayOffset));
    return DateTime(d.year, d.month, d.day, hour, minute);
  }

  return [
    // Bugün
    TransactionEntity(
      id: 101,
      title: 'Sabah Kahvesi',
      amount: 135,
      date: atDay(0, 9, 20),
      type: TransactionType.expense,
      createdBy: 'demo-user',
    ),
    TransactionEntity(
      id: 102,
      title: 'Öğle Yemeği',
      amount: 340,
      date: atDay(0, 12, 45),
      type: TransactionType.expense,
      createdBy: 'demo-user',
    ),
    TransactionEntity(
      id: 103,
      title: 'Freelance Proje Ödemesi',
      amount: 8500,
      date: atDay(0, 10, 15),
      type: TransactionType.income,
      createdBy: 'demo-user',
    ),
    // Dün
    TransactionEntity(
      id: 104,
      title: 'Migros Market Alışverişi',
      amount: 1420,
      date: atDay(1, 18, 30),
      type: TransactionType.expense,
      createdBy: 'demo-user',
    ),
    TransactionEntity(
      id: 105,
      title: 'Akaryakıt',
      amount: 1850,
      date: atDay(1, 14, 10),
      type: TransactionType.expense,
      createdBy: 'demo-user',
    ),
    // 3 gün önce
    TransactionEntity(
      id: 106,
      title: 'Altın Yatırımı',
      amount: 6000,
      date: atDay(3, 11, 0),
      type: TransactionType.investment,
      createdBy: 'demo-user',
    ),
    TransactionEntity(
      id: 107,
      title: 'Elektrik Faturası',
      amount: 780,
      date: atDay(3, 16, 40),
      type: TransactionType.expense,
      createdBy: 'demo-user',
    ),
    // ~1 ay önce (takvimde geri gidip + arama ile test etmek için)
    TransactionEntity(
      id: 108,
      title: 'Spor Ayakkabı',
      amount: 3450,
      date: atDay(31, 15, 25),
      type: TransactionType.expense,
      createdBy: 'demo-user',
    ),
    TransactionEntity(
      id: 109,
      title: 'Maaş Ödemesi',
      amount: 55000,
      date: atDay(33, 9, 0),
      type: TransactionType.income,
      createdBy: 'demo-user',
    ),
    TransactionEntity(
      id: 110,
      title: 'Kredi Kartı Borç Ödemesi',
      amount: 4200,
      date: atDay(31, 17, 10),
      type: TransactionType.debt,
      createdBy: 'demo-user',
    ),
    TransactionEntity(
      id: 111,
      title: 'Kışlık Mont',
      amount: 4900,
      date: atDay(45, 13, 50),
      type: TransactionType.expense,
      createdBy: 'demo-user',
    ),
  ];
}

class _InMemoryRepo implements TransactionRepository {
  final List<TransactionEntity> _items;
  int _nextId = 1000;

  _InMemoryRepo(List<TransactionEntity> seed)
      : _items = List<TransactionEntity>.from(seed);

  @override
  String get activePlan => 'personal';
  @override
  String? get familyId => null;
  @override
  String? get userId => 'demo-user';

  @override
  Future<List<TransactionEntity>> getAllTransactions() async {
    final copy = List<TransactionEntity>.from(_items);
    copy.sort((a, b) => b.date.compareTo(a.date));
    return copy;
  }

  @override
  Future<int> insert(TransactionEntity transaction) async {
    final id = _nextId++;
    _items.add(transaction.copyWith(id: id));
    return id;
  }

  @override
  Future<int> delete(int id, {String? requestingUserId}) async {
    _items.removeWhere((e) => e.id == id);
    return id;
  }

  @override
  Future<int> update(
    TransactionEntity transaction, {
    String? requestingUserId,
  }) async {
    final idx = _items.indexWhere((e) => e.id == transaction.id);
    if (idx != -1) {
      _items[idx] = transaction;
    }
    return transaction.id ?? 0;
  }
}

class _InMemoryTransactionNotifier extends TransactionNotifier {
  _InMemoryTransactionNotifier(List<TransactionEntity> seed)
      : super(_InMemoryRepo(seed), userId: 'demo-user');
}

class _PreviewAuthNotifier extends StateNotifier<AuthState>
    implements AuthNotifier {
  _PreviewAuthNotifier()
      : super(
          AuthState(
            isGuest: false,
            userId: 'demo-user',
            userName: 'Demo Kullanıcı',
            userEmail: 'demo@ailebutcesi.app',
            activePlan: 'personal',
          ),
        );

  @override
  Future<void> switchPlan(String plan) async {
    state = state.copyWith(activePlan: plan);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EmptyBankDebtNotifier extends StateNotifier<AsyncValue<List<BankDebtEntity>>>
    implements BankDebtNotifier {
  _EmptyBankDebtNotifier() : super(const AsyncValue.data([]));

  @override
  Future<void> loadDebts() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EmptySubscriptionNotifier
    extends StateNotifier<AsyncValue<List<Subscription>>>
    implements SubscriptionNotifier {
  _EmptySubscriptionNotifier()
      : super(
          AsyncValue.data([
            Subscription(
              id: 'sub-1',
              userId: 'demo-user',
              title: 'Spotify Duo',
              amount: 99.99,
              cycle: 'monthly',
              createdAt: DateTime.now(),
            ),
            Subscription(
              id: 'sub-2',
              userId: 'demo-user',
              title: 'YouTube Premium Aile',
              amount: 159.99,
              cycle: 'monthly',
              createdAt: DateTime.now(),
            ),
          ]),
        );

  @override
  Future<void> loadSubscriptions() async {}

  @override
  Future<void> addSubscription(Subscription sub) async {
    final current = List<Subscription>.from(state.valueOrNull ?? []);
    current.add(sub);
    state = AsyncValue.data(current);
  }

  @override
  Future<void> deleteSubscription(String id) async {
    final current = List<Subscription>.from(state.valueOrNull ?? []);
    current.removeWhere((s) => s.id == id);
    state = AsyncValue.data(current);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EmptyGoalNotifier extends StateNotifier<AsyncValue<List<GoalEntity>>>
    implements GoalNotifier {
  _EmptyGoalNotifier()
      : super(
          AsyncValue.data([
            GoalEntity(
              id: 1,
              title: 'Acil Durum Fonu',
              targetAmount: 100000,
              currentAmount: 64500,
              deadline: DateTime.now().add(const Duration(days: 180)),
            ),
            GoalEntity(
              id: 2,
              title: 'Yaz Tatili Birikimi',
              targetAmount: 45000,
              currentAmount: 18200,
              deadline: DateTime.now().add(const Duration(days: 120)),
            ),
          ]),
        );

  @override
  Future<void> loadGoals() async {}

  @override
  Future<void> addGoal(GoalEntity goal) async {
    final current = List<GoalEntity>.from(state.valueOrNull ?? []);
    current.add(goal);
    state = AsyncValue.data(current);
  }

  @override
  Future<void> updateGoalProgress(int id, double newAmount) async {
    final current = (state.valueOrNull ?? []).map((g) {
      if (g.id != id) return g;
      return GoalEntity(
        id: g.id,
        title: g.title,
        targetAmount: g.targetAmount,
        currentAmount: newAmount,
        deadline: g.deadline,
      );
    }).toList();
    state = AsyncValue.data(current);
  }

  @override
  Future<void> deleteGoal(int id) async {
    final current = List<GoalEntity>.from(state.valueOrNull ?? []);
    current.removeWhere((g) => g.id == id);
    state = AsyncValue.data(current);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EmptyBudgetLimitNotifier extends StateNotifier<BudgetLimits>
    implements BudgetLimitNotifier {
  _EmptyBudgetLimitNotifier() : super(BudgetLimits());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
