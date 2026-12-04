import 'package:family_budget_app/presentation/providers/current_day_provider.dart';

enum WeekDayState {
  completed,
  noSpend,
  frozen,
  missed,
  todayPending,
  future,
}

class WeekDayStatus {
  final DateTime date;
  final int weekday; // 1 = Pazartesi .. 7 = Pazar
  final WeekDayState status;

  const WeekDayStatus({
    required this.date,
    required this.weekday,
    required this.status,
  });
}

class StreakMilestone {
  final int targetDays;
  final String titleKey;
  final String iconKey;
  final bool unlocked;

  const StreakMilestone({
    required this.targetDays,
    required this.titleKey,
    required this.iconKey,
    required this.unlocked,
  });
}

/// Kalıcı seri (streak) ve günlük hatırlatıcı durumu.
class StreakData {
  static const int maxMonthlyFreezes = 2;

  /// İşlem girilen veya "Harcama Yapmadım" işaretlenen günler ('YYYY-MM-DD').
  final Set<String> activeDateKeys;

  /// Özel olarak "Bugün Harcama Yapmadım" işaretlenen günler ('YYYY-MM-DD').
  final Set<String> noSpendDateKeys;

  /// Seri koruma (Freeze) hakkıyla kurtarılmış günler ('YYYY-MM-DD').
  final Set<String> frozenDateKeys;

  /// Bu ay kalan seri koruma hakkı (en fazla 2).
  final int freezesRemaining;

  /// Koruma hakkının en son sıfırlandığı ay ('YYYY-MM').
  final String freezeResetMonth;

  /// Tüm zamanların en uzun serisi.
  final int longestStreak;

  /// Akşam motivasyon bildirimi açık mı?
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;

  const StreakData({
    this.activeDateKeys = const {},
    this.noSpendDateKeys = const {},
    this.frozenDateKeys = const {},
    this.freezesRemaining = maxMonthlyFreezes,
    this.freezeResetMonth = '',
    this.longestStreak = 0,
    this.reminderEnabled = true,
    this.reminderHour = 21,
    this.reminderMinute = 0,
  });

  StreakData copyWith({
    Set<String>? activeDateKeys,
    Set<String>? noSpendDateKeys,
    Set<String>? frozenDateKeys,
    int? freezesRemaining,
    String? freezeResetMonth,
    int? longestStreak,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) {
    return StreakData(
      activeDateKeys: activeDateKeys ?? this.activeDateKeys,
      noSpendDateKeys: noSpendDateKeys ?? this.noSpendDateKeys,
      frozenDateKeys: frozenDateKeys ?? this.frozenDateKeys,
      freezesRemaining: freezesRemaining ?? this.freezesRemaining,
      freezeResetMonth: freezeResetMonth ?? this.freezeResetMonth,
      longestStreak: longestStreak ?? this.longestStreak,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
    );
  }

  Map<String, dynamic> toMap() => {
        'activeDateKeys': activeDateKeys.toList(),
        'noSpendDateKeys': noSpendDateKeys.toList(),
        'frozenDateKeys': frozenDateKeys.toList(),
        'freezesRemaining': freezesRemaining,
        'freezeResetMonth': freezeResetMonth,
        'longestStreak': longestStreak,
        'reminderEnabled': reminderEnabled,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
      };

  factory StreakData.fromMap(Map<String, dynamic> map) {
    return StreakData(
      activeDateKeys: Set<String>.from(
        (map['activeDateKeys'] as List<dynamic>?) ?? const [],
      ),
      noSpendDateKeys: Set<String>.from(
        (map['noSpendDateKeys'] as List<dynamic>?) ?? const [],
      ),
      frozenDateKeys: Set<String>.from(
        (map['frozenDateKeys'] as List<dynamic>?) ?? const [],
      ),
      freezesRemaining:
          (map['freezesRemaining'] as num?)?.toInt() ?? maxMonthlyFreezes,
      freezeResetMonth: (map['freezeResetMonth'] as String?) ?? '',
      longestStreak: (map['longestStreak'] as num?)?.toInt() ?? 0,
      reminderEnabled: (map['reminderEnabled'] as bool?) ?? true,
      reminderHour: (map['reminderHour'] as num?)?.toInt() ?? 21,
      reminderMinute: (map['reminderMinute'] as num?)?.toInt() ?? 0,
    );
  }
}

class StreakEvaluation {
  final int currentStreak;
  final int longestStreak;
  final bool completedToday;
  final bool isNoSpendToday;
  final bool atRiskToday;
  final int freezesRemaining;
  final int autoAppliedFreezeCount;
  final List<WeekDayStatus> currentWeekDays;
  final List<StreakMilestone> milestones;

  const StreakEvaluation({
    required this.currentStreak,
    required this.longestStreak,
    required this.completedToday,
    required this.isNoSpendToday,
    required this.atRiskToday,
    required this.freezesRemaining,
    required this.autoAppliedFreezeCount,
    required this.currentWeekDays,
    required this.milestones,
  });

  StreakMilestone? get nextMilestone {
    for (final m in milestones) {
      if (!m.unlocked) return m;
    }
    return null;
  }
}

/// Saf (side-effect'siz), tamamen test edilebilir Streak hesaplama motoru.
class StreakEngine {
  static String dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String monthKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$y-$m';
  }

  static DateTime? parseDateKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  /// Ay değiştiyse koruma haklarını yeniler ve 1-2 günlük küçük boşluklarda
  /// kalan koruma hakkı varsa otomatik seri dondurma uygular.
  static ({StreakData normalizedData, int newlyAppliedFreezes})
      applyMonthlyResetAndFreezes(StreakData data, DateTime today) {
    final normalizedToday = normalizeCalendarDay(today);
    final currentMonth = monthKey(normalizedToday);

    int freezesLeft = data.freezesRemaining;
    String resetMonth = data.freezeResetMonth;

    if (resetMonth != currentMonth) {
      freezesLeft = StreakData.maxMonthlyFreezes;
      resetMonth = currentMonth;
    }

    final frozenKeys = Set<String>.from(data.frozenDateKeys);
    final allCovered = {...data.activeDateKeys, ...frozenKeys};

    // Bugün hariç, dünden geriye en son aktif/korunan günü bul
    DateTime? lastCoveredBeforeToday;
    for (final key in allCovered) {
      final parsed = parseDateKey(key);
      if (parsed == null) continue;
      if (parsed.isBefore(normalizedToday)) {
        if (lastCoveredBeforeToday == null ||
            parsed.isAfter(lastCoveredBeforeToday)) {
          lastCoveredBeforeToday = parsed;
        }
      }
    }

    int newlyApplied = 0;
    if (lastCoveredBeforeToday != null && freezesLeft > 0) {
      final yesterday = DateTime(
        normalizedToday.year,
        normalizedToday.month,
        normalizedToday.day - 1,
      );
      final gapDays = yesterday.difference(lastCoveredBeforeToday).inDays;

      // Kaçırılan gün sayısı mevcut koruma hakkından az veya eşitse seriyi kurtar
      if (gapDays > 0 && gapDays <= freezesLeft) {
        for (int i = 1; i <= gapDays; i++) {
          final missedDay = DateTime(
            lastCoveredBeforeToday.year,
            lastCoveredBeforeToday.month,
            lastCoveredBeforeToday.day + i,
          );
          final key = dateKey(missedDay);
          if (!allCovered.contains(key)) {
            frozenKeys.add(key);
            freezesLeft--;
            newlyApplied++;
          }
        }
      }
    }

    final updated = data.copyWith(
      frozenDateKeys: frozenKeys,
      freezesRemaining: freezesLeft,
      freezeResetMonth: resetMonth,
    );

    return (normalizedData: updated, newlyAppliedFreezes: newlyApplied);
  }

  /// Mevcut seri, haftalık durum halkaları ve rozetleri hesaplar.
  static StreakEvaluation evaluate(StreakData data, DateTime today) {
    final normalizedToday = normalizeCalendarDay(today);
    final resetResult = applyMonthlyResetAndFreezes(data, normalizedToday);
    final effective = resetResult.normalizedData;

    final todayKey = dateKey(normalizedToday);
    final completedToday = effective.activeDateKeys.contains(todayKey);
    final isNoSpendToday = effective.noSpendDateKeys.contains(todayKey);

    final covered = {
      ...effective.activeDateKeys,
      ...effective.frozenDateKeys,
    };

    // Bugün tamamlandıysa bugünden, henüz tamamlanmadıysa dünden geriye say.
    // Böylece sabah 00:01'de seri haksız yere 0'a düşmez; gün içinde tamamlanmayı bekler.
    DateTime cursor = completedToday
        ? normalizedToday
        : DateTime(
            normalizedToday.year,
            normalizedToday.month,
            normalizedToday.day - 1,
          );

    int currentStreak = 0;
    while (covered.contains(dateKey(cursor))) {
      currentStreak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }

    final bestStreak =
        currentStreak > effective.longestStreak ? currentStreak : effective.longestStreak;

    // Bu haftanın 7 günü (Pazartesi .. Pazar)
    final monday = normalizedToday
        .subtract(Duration(days: normalizedToday.weekday - 1));
    final weekDays = List<WeekDayStatus>.generate(7, (idx) {
      final d = DateTime(monday.year, monday.month, monday.day + idx);
      final k = dateKey(d);
      final WeekDayState status;
      if (d.isAfter(normalizedToday)) {
        status = WeekDayState.future;
      } else if (effective.noSpendDateKeys.contains(k) &&
          effective.activeDateKeys.contains(k)) {
        status = WeekDayState.noSpend;
      } else if (effective.activeDateKeys.contains(k)) {
        status = WeekDayState.completed;
      } else if (effective.frozenDateKeys.contains(k)) {
        status = WeekDayState.frozen;
      } else if (isSameCalendarDay(d, normalizedToday)) {
        status = WeekDayState.todayPending;
      } else {
        status = WeekDayState.missed;
      }
      return WeekDayStatus(date: d, weekday: idx + 1, status: status);
    });

    const targets = [
      (days: 3, title: 'badge_3_days', icon: 'spark'),
      (days: 7, title: 'badge_7_days', icon: 'flame'),
      (days: 14, title: 'badge_14_days', icon: 'bolt'),
      (days: 30, title: 'badge_30_days', icon: 'crown'),
      (days: 100, title: 'badge_100_days', icon: 'legend'),
    ];

    final milestones = targets
        .map(
          (t) => StreakMilestone(
            targetDays: t.days,
            titleKey: t.title,
            iconKey: t.icon,
            unlocked: bestStreak >= t.days,
          ),
        )
        .toList(growable: false);

    return StreakEvaluation(
      currentStreak: currentStreak,
      longestStreak: bestStreak,
      completedToday: completedToday,
      isNoSpendToday: isNoSpendToday,
      atRiskToday: currentStreak > 0 && !completedToday,
      freezesRemaining: effective.freezesRemaining,
      autoAppliedFreezeCount: resetResult.newlyAppliedFreezes,
      currentWeekDays: weekDays,
      milestones: milestones,
    );
  }
}
