import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:family_budget_app/core/services/streak_reminder_service.dart';
import 'package:family_budget_app/domain/entities/streak_data.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/auth_provider.dart';
import 'package:family_budget_app/presentation/providers/current_day_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final streakReminderServiceProvider = Provider<StreakReminderService>((ref) {
  return StreakReminderService();
});

final streakProvider = StateNotifierProvider<StreakNotifier, StreakData>((ref) {
  final auth = ref.watch(authProvider);
  final reminderService = ref.watch(streakReminderServiceProvider);

  final notifier = StreakNotifier(
    userId: auth.isGuest ? null : auth.userId,
    reminderService: reminderService,
    getToday: () => ref.read(currentDayProvider),
    getLang: () => ref.read(languageProvider),
  );

  // İşlemler yüklendiğinde veya yeni işlem eklendiğinde ilgili günleri seriye işle
  ref.listen<AsyncValue<List<TransactionEntity>>>(
    transactionProvider,
    (prev, next) {
      next.whenData((transactions) {
        notifier.syncFromTransactions(transactions);
      });
    },
    fireImmediately: true,
  );

  // Gün değiştiğinde (gece yarısı / arka plandan dönüş) seri ve hatırlatıcıyı tazele
  ref.listen<DateTime>(currentDayProvider, (prev, next) {
    notifier.onDayChanged(next);
  });

  // Dil değiştiğinde planlanan filozof sözü bildirimlerini yeni dilde yenile
  ref.listen<String>(languageProvider, (prev, next) {
    if (prev != next) {
      notifier.rescheduleReminders();
    }
  });

  return notifier;
});

/// Mevcut seri, haftalık halkalar, rozetler ve bugünün durumunu reaktif olarak döner.
final streakEvaluationProvider = Provider<StreakEvaluation>((ref) {
  final data = ref.watch(streakProvider);
  final today = ref.watch(currentDayProvider);
  return StreakEngine.evaluate(data, today);
});

class StreakNotifier extends StateNotifier<StreakData> {
  static const String _prefsKeyPrefix = 'streak_state_v2_';

  final String? userId;
  final StreakReminderService reminderService;
  final DateTime Function() getToday;
  final String Function() getLang;
  final bool enableCloudSync;

  StreakNotifier({
    required this.userId,
    required this.reminderService,
    required this.getToday,
    required this.getLang,
    this.enableCloudSync = true,
    StreakData? initialState,
  }) : super(initialState ?? const StreakData()) {
    if (initialState == null) {
      _loadInitial();
    }
  }

  String get _prefsKey => '$_prefsKeyPrefix${userId ?? 'guest'}';

  Future<void> _loadInitial() async {
    await _loadFromLocal();
    if (enableCloudSync && userId != null) {
      await _mergeFromFirestore();
    }
    _normalizeAndPersist(syncCloud: false);
  }

  Future<void> _loadFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        if (mounted) {
          state = StreakData.fromMap(decoded);
        }
      }
    } catch (e) {
      debugPrint('Streak local load error: $e');
    }
  }

  Future<void> _saveToLocal(StreakData data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(data.toMap()));
    } catch (e) {
      debugPrint('Streak local save error: $e');
    }
  }

  DocumentReference<Map<String, dynamic>>? _firestoreDoc() {
    if (!enableCloudSync || userId == null) return null;
    try {
      return FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('meta')
          .doc('streak');
    } catch (_) {
      return null;
    }
  }

  Future<void> _mergeFromFirestore() async {
    final docRef = _firestoreDoc();
    if (docRef == null) return;
    try {
      final snap = await docRef.get();
      if (!snap.exists || snap.data() == null || !mounted) return;
      final remote = StreakData.fromMap(snap.data()!);

      final mergedActive = {...state.activeDateKeys, ...remote.activeDateKeys};
      final mergedNoSpend = {
        ...state.noSpendDateKeys,
        ...remote.noSpendDateKeys,
      };
      final mergedFrozen = {...state.frozenDateKeys, ...remote.frozenDateKeys};
      final mergedLongest = state.longestStreak > remote.longestStreak
          ? state.longestStreak
          : remote.longestStreak;

      state = state.copyWith(
        activeDateKeys: mergedActive,
        noSpendDateKeys: mergedNoSpend,
        frozenDateKeys: mergedFrozen,
        longestStreak: mergedLongest,
      );
    } catch (e) {
      debugPrint('Streak Firestore merge skipped: $e');
    }
  }

  Future<void> _saveToFirestore(StreakData data) async {
    final docRef = _firestoreDoc();
    if (docRef == null) return;
    try {
      await docRef.set(data.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Streak Firestore save skipped: $e');
    }
  }

  /// Mevcut işlem listesindeki tarihleri seriye dahil eder (geriye dönük uyumlu).
  void syncFromTransactions(List<TransactionEntity> transactions) {
    if (transactions.isEmpty) return;

    final today = normalizeCalendarDay(getToday());
    final updatedActive = Set<String>.from(state.activeDateKeys);
    bool changed = false;

    for (final txn in transactions) {
      final txnDay = normalizeCalendarDay(txn.date);
      // Gelecek tarihli planlı kayıtlar bugünkü seriyi yapay olarak etkilemez
      if (txnDay.isAfter(today)) continue;
      final key = StreakEngine.dateKey(txnDay);
      if (updatedActive.add(key)) {
        changed = true;
      }
    }

    if (changed) {
      state = state.copyWith(activeDateKeys: updatedActive);
      _normalizeAndPersist();
    }
  }

  /// "Bugün Harcama Yapmadım" check-in aksiyonu.
  Future<void> checkInNoSpendToday() async {
    final todayKey = StreakEngine.dateKey(getToday());
    final updatedActive = {...state.activeDateKeys, todayKey};
    final updatedNoSpend = {...state.noSpendDateKeys, todayKey};

    state = state.copyWith(
      activeDateKeys: updatedActive,
      noSpendDateKeys: updatedNoSpend,
    );
    await _normalizeAndPersist();
  }

  Future<void> setReminderEnabled(bool enabled) async {
    if (enabled) {
      await reminderService.requestPermissions();
    }
    state = state.copyWith(reminderEnabled: enabled);
    await _saveToLocal(state);
    await _saveToFirestore(state);
    await rescheduleReminders();
  }

  Future<void> setReminderTime(int hour, int minute) async {
    state = state.copyWith(reminderHour: hour, reminderMinute: minute);
    await _saveToLocal(state);
    await _saveToFirestore(state);
    await rescheduleReminders();
  }

  Future<ReminderPreviewPayload> sendTestReminder() {
    final eval = StreakEngine.evaluate(state, getToday());
    return reminderService.sendTestReminder(
      currentStreak: eval.currentStreak,
      lang: getLang(),
      referenceDate: getToday(),
    );
  }

  void onDayChanged(DateTime newToday) {
    _normalizeAndPersist();
  }

  Future<void> rescheduleReminders() async {
    final eval = StreakEngine.evaluate(state, getToday());
    await reminderService.syncDailyReminders(
      enabled: state.reminderEnabled,
      hour: state.reminderHour,
      minute: state.reminderMinute,
      completedToday: eval.completedToday,
      currentStreak: eval.currentStreak,
      lang: getLang(),
    );
  }

  Future<void> _normalizeAndPersist({bool syncCloud = true}) async {
    final today = getToday();
    final reset = StreakEngine.applyMonthlyResetAndFreezes(state, today);
    final eval = StreakEngine.evaluate(reset.normalizedData, today);

    final nextData = reset.normalizedData.copyWith(
      longestStreak: eval.longestStreak,
    );

    if (mounted) {
      state = nextData;
    }

    await _saveToLocal(nextData);
    if (syncCloud) {
      await _saveToFirestore(nextData);
    }
    await rescheduleReminders();
  }
}
