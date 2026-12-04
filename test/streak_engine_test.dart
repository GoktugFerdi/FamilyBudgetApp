import 'package:family_budget_app/core/constants/philosopher_quotes.dart';
import 'package:family_budget_app/core/services/streak_reminder_service.dart';
import 'package:family_budget_app/domain/entities/streak_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 4); // Cuma

  group('StreakEngine hesaplama kuralları', () {
    test('Ardışık aktif günlerde mevcut seri ve bugünkü tamamlanma doğru hesaplanır', () {
      final data = StreakData(
        activeDateKeys: {'2026-12-02', '2026-12-03', '2026-12-04'},
        freezeResetMonth: '2026-12',
      );

      final eval = StreakEngine.evaluate(data, today);
      expect(eval.currentStreak, 3);
      expect(eval.longestStreak, 3);
      expect(eval.completedToday, isTrue);
      expect(eval.atRiskToday, isFalse);
      expect(eval.milestones.first.unlocked, isTrue); // 3 gün rozeti
    });

    test('Bugün henüz giriş yapılmadıysa seri sıfırlanmaz, atRiskToday true olur', () {
      final data = StreakData(
        activeDateKeys: {'2026-12-02', '2026-12-03'},
        freezeResetMonth: '2026-12',
      );

      final eval = StreakEngine.evaluate(data, today);
      expect(eval.currentStreak, 2);
      expect(eval.completedToday, isFalse);
      expect(eval.atRiskToday, isTrue);
    });

    test('1 gün unutulduğunda aylık Seri Koruma (Freeze) otomatik devreye girer', () {
      // 2 Aralık aktif, 3 Aralık kaçırıldı, bugün 4 Aralık
      final data = StreakData(
        activeDateKeys: {'2026-12-01', '2026-12-02'},
        freezesRemaining: 2,
        freezeResetMonth: '2026-12',
      );

      final eval = StreakEngine.evaluate(data, today);
      expect(eval.autoAppliedFreezeCount, 1);
      expect(eval.freezesRemaining, 1);
      // 1 Aralık + 2 Aralık + 3 Aralık (donduruldu) = 3 günlük seri korundu!
      expect(eval.currentStreak, 3);
      expect(eval.atRiskToday, isTrue);
    });

    test('Yeni aya geçildiğinde Seri Koruma hakkı 2 olarak yenilenir', () {
      final data = StreakData(
        activeDateKeys: {'2026-11-30'},
        freezesRemaining: 0,
        freezeResetMonth: '2026-11',
      );

      final dec1 = DateTime(2026, 12, 1);
      final reset = StreakEngine.applyMonthlyResetAndFreezes(data, dec1);
      expect(reset.normalizedData.freezeResetMonth, '2026-12');
      expect(reset.normalizedData.freezesRemaining, 2);
    });

    test('Harcamasız Gün (No-Spend) haftalık şeritte özel durumla işaretlenir', () {
      final data = StreakData(
        activeDateKeys: {'2026-12-04'},
        noSpendDateKeys: {'2026-12-04'},
        freezeResetMonth: '2026-12',
      );

      final eval = StreakEngine.evaluate(data, today);
      expect(eval.completedToday, isTrue);
      expect(eval.isNoSpendToday, isTrue);
      // Cuma = weekday 5 (index 4)
      expect(eval.currentWeekDays[4].status, WeekDayState.noSpend);
    });
  });

  group('Filozof Sözleri & Bildirim Önizleme', () {
    test('Her gün için TR ve EN filozof sözü üretilir', () {
      final trQuote = PhilosopherQuotes.forDate(today, lang: 'tr');
      final enQuote = PhilosopherQuotes.forDate(today, lang: 'en');
      final tomorrowTr = PhilosopherQuotes.forDate(
        DateTime(2026, 12, 5),
        lang: 'tr',
      );

      expect(trQuote.text, isNotEmpty);
      expect(trQuote.author, isNotEmpty);
      expect(enQuote.text, isNotEmpty);
      expect(trQuote.text, isNot(equals(tomorrowTr.text)));
    });

    test('StreakReminderService seri sayısını ve filozof sözünü bildirim metnine yerleştirir', () {
      final service = StreakReminderService();
      final payload = service.buildPayload(
        targetDate: today,
        currentStreak: 7,
        lang: 'tr',
      );

      expect(payload.title, contains('7'));
      expect(payload.body, contains(payload.quote.author));
    });
  });
}
