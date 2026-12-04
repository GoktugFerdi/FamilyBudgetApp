import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Verilen [DateTime] değerini saat/dakika/saniye bilgisinden arındırarak
/// yalnızca takvim gününe (00:00:00) normalize eder.
DateTime normalizeCalendarDay(DateTime date) =>
    DateTime(date.year, date.month, date.day);

/// İki [DateTime] nesnesinin aynı takvim gününe denk gelip gelmediğini döner.
bool isSameCalendarDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Uygulamanın mevcut takvim gününü (normalize edilmiş) tutan provider.
/// Gece yarısı otomatik güncellenir ve uygulama arka plandan döndüğünde
/// [CurrentDayNotifier.refreshIfNeeded] ile senkronize edilir.
final currentDayProvider =
    StateNotifierProvider<CurrentDayNotifier, DateTime>((ref) {
  return CurrentDayNotifier();
});

class CurrentDayNotifier extends StateNotifier<DateTime> {
  final DateTime Function() _nowProvider;
  Timer? _midnightTimer;

  CurrentDayNotifier({DateTime Function()? nowProvider})
      : _nowProvider = nowProvider ?? DateTime.now,
        super(normalizeCalendarDay((nowProvider ?? DateTime.now)())) {
    _scheduleMidnightTick();
  }

  /// Uygulama arka plandan ön plana döndüğünde veya manuel yenilemede
  /// takvim günü değişmişse state'i günceller. Gün değişmemişse rebuild yapmaz.
  void refreshIfNeeded() {
    final today = normalizeCalendarDay(_nowProvider());
    if (!isSameCalendarDay(today, state)) {
      state = today;
    }
    _scheduleMidnightTick();
  }

  /// Testler için günü doğrudan ayarlamaya izin verir.
  void setDayForTesting(DateTime day) {
    state = normalizeCalendarDay(day);
  }

  void _scheduleMidnightTick() {
    _midnightTimer?.cancel();
    final now = _nowProvider();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1, 0, 0, 1);
    final delay = nextMidnight.difference(now);
    if (delay.isNegative) return;

    _midnightTimer = Timer(delay, () {
      if (!mounted) return;
      final today = normalizeCalendarDay(_nowProvider());
      if (!isSameCalendarDay(today, state)) {
        state = today;
      }
      _scheduleMidnightTick();
    });
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    super.dispose();
  }
}
