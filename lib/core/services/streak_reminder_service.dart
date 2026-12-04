import 'package:family_budget_app/core/constants/philosopher_quotes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class ReminderPreviewPayload {
  final String title;
  final String body;
  final PhilosopherQuote quote;

  const ReminderPreviewPayload({
    required this.title,
    required this.body,
    required this.quote,
  });
}

/// Günlük seri koruma ve filozof sözü temalı akıllı yerel bildirim servisi.
/// Web ve birim test ortamlarında güvenle sessizce pas geçer; Android/iOS'ta
/// önümüzdeki 7 gün için her güne farklı bir filozof sözü planlar.
class StreakReminderService {
  static const int _baseNotificationId = 7000;
  static const int _scheduledDaysWindow = 7;
  static const String _channelId = 'daily_streak_motivation';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  bool get _isMobileNative =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> ensureInitialized() async {
    if (_initialized || !_isMobileNative) return;
    try {
      tz_data.initializeTimeZones();
      _configureLocalTimeZone();

      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );

      await _plugin.initialize(settings: initSettings);
      _initialized = true;
    } catch (e) {
      debugPrint('StreakReminderService init skipped: $e');
    }
  }

  void _configureLocalTimeZone() {
    try {
      final offset = DateTime.now().timeZoneOffset;
      final locations = tz.timeZoneDatabase.locations.values;
      for (final loc in locations) {
        if (loc.currentTimeZone.offset == offset) {
          tz.setLocalLocation(loc);
          return;
        }
      }
      tz.setLocalLocation(tz.UTC);
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
  }

  Future<bool> requestPermissions() async {
    if (!_isMobileNative) return true;
    await ensureInitialized();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return (await androidPlugin?.requestNotificationsPermission()) ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        return (await iosPlugin?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            )) ??
            true;
      }
    } catch (e) {
      debugPrint('StreakReminderService permission error: $e');
    }
    return false;
  }

  /// Belirli bir gün ve seri sayısı için bildirim başlığı ve filozof sözü üretir.
  ReminderPreviewPayload buildPayload({
    required DateTime targetDate,
    required int currentStreak,
    required String lang,
  }) {
    final quote = PhilosopherQuotes.forDate(targetDate, lang: lang);
    final bool isEn = lang == 'en';

    final String title;
    if (currentStreak > 0) {
      title = isEn
          ? '🔥 Protect your $currentStreak-day streak!'
          : '🔥 $currentStreak günlük serini koru!';
    } else {
      title = isEn
          ? '✨ Start your budget streak today'
          : '✨ Bugün yeni bir bütçe serisi başlat';
    }

    final String cta = isEn
        ? 'Log today\'s spending or tap No-Spend.'
        : 'Bugünkü harcamanı ekle ya da "Harcama Yapmadım" de.';

    final body = '${quote.formatted()}\n$cta';
    return ReminderPreviewPayload(title: title, body: body, quote: quote);
  }

  NotificationDetails _details(String lang) {
    final isEn = lang == 'en';
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        isEn ? 'Daily Streak & Wisdom' : 'Günlük Seri & Filozof Sözleri',
        channelDescription: isEn
            ? 'Smart daily reminders with inspiring philosopher quotes'
            : 'Ünlü filozoflardan motive edici günlük bütçe hatırlatıcıları',
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: const BigTextStyleInformation(''),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  /// Mevcut tüm seri hatırlatıcılarını iptal eder.
  Future<void> cancelAllReminders() async {
    if (!_isMobileNative) return;
    await ensureInitialized();
    if (!_initialized) return;
    for (int i = 0; i < _scheduledDaysWindow; i++) {
      try {
        await _plugin.cancel(id: _baseNotificationId + i);
      } catch (_) {}
    }
  }

  /// Önümüzdeki 7 gün için her güne ayrı bir filozof sözü planlar.
  /// [completedToday] true ise bugünün bildirimi atlanır (sıfır spam).
  Future<void> syncDailyReminders({
    required bool enabled,
    required int hour,
    required int minute,
    required bool completedToday,
    required int currentStreak,
    required String lang,
  }) async {
    if (!_isMobileNative) return;
    await cancelAllReminders();
    if (!enabled || !_initialized) return;

    await ensureInitialized();
    final now = DateTime.now();

    for (int dayOffset = 0; dayOffset < _scheduledDaysWindow; dayOffset++) {
      if (dayOffset == 0 && completedToday) continue;

      final targetLocal = DateTime(
        now.year,
        now.month,
        now.day + dayOffset,
        hour,
        minute,
      );
      if (!targetLocal.isAfter(now)) continue;

      final payload = buildPayload(
        targetDate: targetLocal,
        currentStreak: currentStreak,
        lang: lang,
      );

      final tzDate = tz.TZDateTime.from(targetLocal, tz.local);
      try {
        await _plugin.zonedSchedule(
          id: _baseNotificationId + dayOffset,
          scheduledDate: tzDate,
          notificationDetails: _details(lang),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: payload.title,
          body: payload.body,
        );
      } catch (e) {
        debugPrint('Reminder schedule error (day $dayOffset): $e');
      }
    }
  }

  /// Anlık test/önizleme bildirimi gönderir (mobilde gerçek bildirim, web'de
  /// payload'ı döndürerek uygulama içi bildirim önizlemesi sağlar).
  Future<ReminderPreviewPayload> sendTestReminder({
    required int currentStreak,
    required String lang,
    DateTime? referenceDate,
  }) async {
    final targetDate = referenceDate ?? DateTime.now();
    final payload = buildPayload(
      targetDate: targetDate,
      currentStreak: currentStreak,
      lang: lang,
    );

    if (_isMobileNative) {
      await requestPermissions();
      try {
        await _plugin.show(
          id: _baseNotificationId + 99,
          title: payload.title,
          body: payload.body,
          notificationDetails: _details(lang),
        );
      } catch (e) {
        debugPrint('Test notification error: $e');
      }
    }
    return payload;
  }
}
