import 'package:family_budget_app/data/repositories/transaction_repository.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/auth_provider.dart';
import 'package:family_budget_app/presentation/providers/current_day_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:family_budget_app/presentation/screens/transaction_history_screen.dart';
import 'package:family_budget_app/presentation/screens/transactions_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubRepo implements TransactionRepository {
  @override
  String get activePlan => 'personal';
  @override
  String? get familyId => null;
  @override
  String? get userId => 'u1';
  @override
  Future<List<TransactionEntity>> getAllTransactions() async => const [];
  @override
  Future<int> insert(TransactionEntity transaction) async => 1;
  @override
  Future<int> delete(int id, {String? requestingUserId}) async => id;
  @override
  Future<int> update(
    TransactionEntity transaction, {
    String? requestingUserId,
  }) async =>
      transaction.id ?? 1;
}

class _StubTransactionNotifier extends TransactionNotifier {
  _StubTransactionNotifier(List<TransactionEntity> items) : super(_StubRepo()) {
    state = AsyncValue.data(items);
  }
  @override
  Future<void> loadTransactions() async {}
}

class _StubAuthNotifier extends StateNotifier<AuthState>
    implements AuthNotifier {
  _StubAuthNotifier()
      : super(
          AuthState(
            isGuest: false,
            userId: 'u1',
            userName: 'Test',
            activePlan: 'personal',
          ),
        );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'language_code': 'tr'});
  });

  final fixedNow = DateTime(2026, 12, 4, 14, 0);

  Widget wrapWithProviders(Widget child, List<TransactionEntity> items) {
    return ProviderScope(
      overrides: [
        currentDayProvider.overrideWith(
          (ref) => CurrentDayNotifier(nowProvider: () => fixedNow),
        ),
        transactionProvider.overrideWith(
          (ref) => _StubTransactionNotifier(items),
        ),
        authProvider.overrideWith((ref) => _StubAuthNotifier()),
      ],
      child: MaterialApp(home: child),
    );
  }

  testWidgets('TransactionsScreen sadece bugünü gösterir ve geçmişi gizler',
      (tester) async {
    final items = [
      TransactionEntity(
        id: 1,
        title: 'Bugünkü Kahve',
        amount: 95,
        date: DateTime(2026, 12, 4, 10, 30),
        type: TransactionType.expense,
      ),
      TransactionEntity(
        id: 2,
        title: 'Geçen Ayki Ayakkabı',
        amount: 2500,
        date: DateTime(2026, 11, 10, 16, 0),
        type: TransactionType.expense,
      ),
    ];

    await tester.pumpWidget(wrapWithProviders(const TransactionsScreen(), items));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Bugünün İşlemleri'), findsOneWidget);
    expect(find.text('Bugünkü Kahve'), findsOneWidget);
    expect(find.text('Geçen Ayki Ayakkabı'), findsNothing);
  });

  testWidgets('TransactionsScreen bugün boşsa Geçmiş İşlemler butonunu gösterir',
      (tester) async {
    final items = [
      TransactionEntity(
        id: 2,
        title: 'Dünkü Alışveriş',
        amount: 450,
        date: DateTime(2026, 12, 3, 18, 0),
        type: TransactionType.expense,
      ),
    ];

    await tester.pumpWidget(wrapWithProviders(const TransactionsScreen(), items));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Bugün henüz işlem girilmedi.'), findsOneWidget);
    expect(find.text('Geçmiş İşlemlere Göz At'), findsOneWidget);
  });

  testWidgets('TransactionHistoryScreen initialDate ile geçmiş güne açılır',
      (tester) async {
    final items = [
      TransactionEntity(
        id: 2,
        title: 'Geçen Ayki Ayakkabı',
        amount: 2500,
        date: DateTime(2026, 11, 10, 16, 0),
        type: TransactionType.expense,
      ),
    ];

    await tester.pumpWidget(
      wrapWithProviders(
        TransactionHistoryScreen(initialDate: DateTime(2026, 11, 10)),
        items,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Geçmiş İşlemler'), findsOneWidget);
    expect(find.text('Kasım 2026'), findsOneWidget);
    expect(find.text('Geçen Ayki Ayakkabı'), findsOneWidget);
  });
}
