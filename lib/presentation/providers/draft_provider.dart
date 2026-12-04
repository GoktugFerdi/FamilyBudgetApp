import 'package:family_budget_app/core/services/notification_parser_service.dart';
import 'package:family_budget_app/domain/entities/draft_transaction.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── KVKK Onay Provider'ı ────────────────────────────────────────────────────

const _kConsentKey = 'notification_consent_v1';

/// Kullanıcının bildirim okuma iznini verip vermediği.
final notificationConsentProvider =
    StateNotifierProvider<NotificationConsentNotifier, bool>((ref) {
  return NotificationConsentNotifier();
});

class NotificationConsentNotifier extends StateNotifier<bool> {
  NotificationConsentNotifier() : super(false) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) state = prefs.getBool(_kConsentKey) ?? false;
  }

  Future<void> setConsent(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kConsentKey, value);
    if (mounted) state = value;
    if (value) {
      // Onay verildiyse native servisi başlat
      await DraftNotifier._channel
          .invokeMethod('startListening')
          .catchError((_) {});
    } else {
      await DraftNotifier._channel
          .invokeMethod('stopListening')
          .catchError((_) {});
    }
  }
}

// ─── Taslak Havuzu Provider'ı ─────────────────────────────────────────────────

final draftProvider =
    StateNotifierProvider<DraftNotifier, List<DraftTransaction>>((ref) {
  return DraftNotifier(ref);
});

class DraftNotifier extends StateNotifier<List<DraftTransaction>> {
  final Ref _ref;

  /// Native Android NotificationListenerService ile Flutter arasındaki köprü.
  static const _channel =
      MethodChannel('com.familybudget.app/notifications');

  DraftNotifier(this._ref) : super([]) {
    _setupMethodCallHandler();
  }

  /// Native taraftan gelen bildirimleri dinler.
  void _setupMethodCallHandler() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onNotification') {
        final args = call.arguments as Map<dynamic, dynamic>;
        final hasConsent = _ref.read(notificationConsentProvider);

        // Onay yoksa hiçbir şey işleme
        if (!hasConsent) return;

        final draft = NotificationParserService.parse(
          title: args['title'] as String? ?? '',
          body: args['body'] as String? ?? '',
          packageName: args['package'] as String? ?? '',
          notificationId: args['id'] as String? ??
              DateTime.now().millisecondsSinceEpoch.toString(),
        );

        if (draft != null) {
          // Aynı ID'li taslak zaten varsa ekleme
          if (state.any((d) => d.id == draft.id)) return;
          if (mounted) state = [...state, draft];
        }
      }
    });
  }

  void approveDraft(String draftId) {
    if (mounted) state = state.where((d) => d.id != draftId).toList();
    // Not: Asıl ekleme işlemi draft_transactions_screen.dart içinde
    // transactionProvider üzerinden yapılır.
  }

  void rejectDraft(String draftId) {
    if (mounted) state = state.where((d) => d.id != draftId).toList();
  }

  void clearAll() {
    if (mounted) state = [];
  }
}
