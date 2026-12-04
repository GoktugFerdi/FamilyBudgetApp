import 'dart:convert';

import 'package:family_budget_app/domain/entities/scanned_receipt.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Katman 2 — Gemini 2.5 Flash Vision (Structured JSON) fiş analiz servisi.
///
/// API Anahtarı Önceliği:
/// 1. `--dart-define=RECEIPT_PROXY_URL=...` (Üretim / Play Store önerilen güvenli proxy)
/// 2. `--dart-define=GEMINI_API_KEY=...` (Derleme zamanı ortam değişkeni)
/// 3. Yerel geliştirme/test için uygulama içi kaydedilen anahtar (`SharedPreferences`)
class GeminiReceiptService {
  static const String _prefsApiKey = 'dev_gemini_api_key_v2';
  static const String _compileTimeApiKey =
      String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
  static const String _proxyUrl =
      String.fromEnvironment('RECEIPT_PROXY_URL', defaultValue: '');

  static const List<String> _fallbackModels = [
    'gemini-flash-lite-latest',
    'gemini-3.1-flash-lite',
    'gemini-flash-latest',
  ];

  final http.Client _client;

  GeminiReceiptService({http.Client? client})
      : _client = client ?? http.Client();

  Future<String?> getEffectiveApiKey() async {
    if (_compileTimeApiKey.trim().isNotEmpty) {
      return _compileTimeApiKey.trim();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsApiKey)?.trim();
      if (saved != null && saved.isNotEmpty) return saved;
    } catch (_) {}
    return null;
  }

  Future<void> saveDevApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await prefs.remove(_prefsApiKey);
    } else {
      await prefs.setString(_prefsApiKey, trimmed);
    }
  }

  bool get hasProxyConfigured => _proxyUrl.trim().isNotEmpty;

  Future<bool> isConfigured() async {
    if (hasProxyConfigured) return true;
    final key = await getEffectiveApiKey();
    return key != null && key.isNotEmpty;
  }

  /// Fiş fotoğrafını Gemini 2.5 Flash Vision'a gönderip yapılandırılmış
  /// [ScannedReceipt] nesnesi döndürür. Hata durumunda `null` döner (hibrit
  /// orkestratör otomatik Katman 1'e düşer).
  Future<ScannedReceipt?> analyzeReceiptImage({
    required Uint8List imageBytes,
    String mimeType = 'image/jpeg',
    DateTime? fallbackDate,
  }) async {
    final useProxy = hasProxyConfigured;
    final apiKey = useProxy ? null : await getEffectiveApiKey();
    if (!useProxy && (apiKey == null || apiKey.isEmpty)) return null;

    const prompt = '''
Sen uzman bir Türkçe alışveriş fişi analiz asistanısın.
Verilen fiş fotoğrafını oku ve yalnızca aşağıdaki JSON şemasına tam uyan bir yanıt üret:
- merchant: Mağaza/işletme adı (kısa ve temiz, örn: "Migros", "BİM", "A101", "Starbucks")
- date: Fiş tarihi "YYYY-MM-DD" formatında (okunamıyorsa boş string "")
- total: Fişin genel toplam tutarı (KDV dahil son ödenecek tutar, sayı olarak)
- suggestedType: "expense", "income", "debt" veya "investment" (alışveriş fişleri için "expense")
- items: Fişteki ürün kalemleri listesi. Her kalem: { "name": "Ürün adı", "quantity": 1, "price": 42.50 }
Not: KDV, ARA TOPLAM, TOPLAM, KREDİ KARTI, PARA ÜSTÜ satırlarını items içine KOYMA.
''';

    final body = {
      'contents': [
        {
          'parts': [
            {'text': prompt},
            {
              'inline_data': {
                'mime_type': mimeType,
                'data': base64Encode(imageBytes),
              },
            },
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.1,
        'responseMimeType': 'application/json',
        'responseSchema': {
          'type': 'OBJECT',
          'properties': {
            'merchant': {'type': 'STRING'},
            'date': {'type': 'STRING'},
            'total': {'type': 'NUMBER'},
            'suggestedType': {'type': 'STRING'},
            'items': {
              'type': 'ARRAY',
              'items': {
                'type': 'OBJECT',
                'properties': {
                  'name': {'type': 'STRING'},
                  'quantity': {'type': 'NUMBER'},
                  'price': {'type': 'NUMBER'},
                },
                'required': ['name', 'price'],
              },
            },
          },
          'required': ['merchant', 'total', 'items'],
        },
      },
    };

    final endpoints = useProxy
        ? [Uri.parse(_proxyUrl.trim())]
        : _fallbackModels
            .map(
              (m) => Uri.parse(
                'https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$apiKey',
              ),
            )
            .toList();

    for (final uri in endpoints) {
      try {
        final response = await _client
            .post(
              uri,
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode(body),
            )
            .timeout(const Duration(seconds: 20));

        if (response.statusCode < 200 || response.statusCode >= 300) {
          debugPrint(
            'GeminiReceiptService HTTP ${response.statusCode}: ${response.body}',
          );
          continue;
        }

        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final candidates = decoded['candidates'] as List<dynamic>?;
        if (candidates == null || candidates.isEmpty) continue;

        final firstCandidate = candidates.first as Map<String, dynamic>;
        final content = firstCandidate['content'] as Map<String, dynamic>?;
        final parts = content?['parts'] as List<dynamic>?;
        if (parts == null || parts.isEmpty) continue;

        final text = (parts.first as Map<String, dynamic>)['text'] as String?;
        if (text == null || text.trim().isEmpty) continue;

        final parsed = parseStructuredJson(text, fallbackDate: fallbackDate);
        if (parsed != null) return parsed;
      } catch (e) {
        debugPrint('GeminiReceiptService error: $e');
      }
    }

    return null;
  }

  /// Gemini'nin döndürdüğü JSON metnini güvenli biçimde [ScannedReceipt]'e çevirir.
  static ScannedReceipt? parseStructuredJson(
    String rawJson, {
    DateTime? fallbackDate,
  }) {
    try {
      var cleaned = rawJson.trim();
      if (cleaned.startsWith('```')) {
        cleaned = cleaned
            .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
            .replaceFirst(RegExp(r'\s*```$'), '')
            .trim();
      }

      final map = jsonDecode(cleaned) as Map<String, dynamic>;
      final merchant = ((map['merchant'] as String?) ?? '').trim();

      DateTime parsedDate = fallbackDate ?? DateTime.now();
      final rawDate = (map['date'] as String?)?.trim() ?? '';
      if (rawDate.isNotEmpty) {
        final dt = DateTime.tryParse(rawDate);
        if (dt != null && dt.year >= 2000 && dt.year <= 2100) {
          final now = DateTime.now();
          parsedDate = DateTime(dt.year, dt.month, dt.day, now.hour, now.minute);
        }
      }

      final rawItems = (map['items'] as List<dynamic>?) ?? const [];
      final items = <ReceiptItem>[];
      for (final entry in rawItems) {
        if (entry is! Map<String, dynamic>) continue;
        final name = ((entry['name'] as String?) ?? '').trim();
        final price = (entry['price'] as num?)?.toDouble() ?? 0.0;
        final qty = (entry['quantity'] as num?)?.toDouble() ?? 1.0;
        if (name.isNotEmpty && price > 0) {
          items.add(
            ReceiptItem(
              name: name,
              price: price,
              quantity: qty > 0 ? qty : 1,
            ),
          );
        }
      }

      double total = (map['total'] as num?)?.toDouble() ?? 0.0;
      if (total <= 0 && items.isNotEmpty) {
        total = items.fold<double>(0, (sum, i) => sum + i.price);
      }

      final rawType = ((map['suggestedType'] as String?) ?? 'expense').toLowerCase();
      final type = switch (rawType) {
        'income' => TransactionType.income,
        'debt' => TransactionType.debt,
        'investment' => TransactionType.investment,
        _ => TransactionType.expense,
      };

      return ScannedReceipt(
        merchant: merchant.isEmpty ? 'Alışveriş Fişi' : merchant,
        date: parsedDate,
        totalAmount: double.parse(total.toStringAsFixed(2)),
        suggestedType: type,
        items: items,
        source: ReceiptScanSource.geminiAi,
        confidence: total > 0 ? 0.96 : 0.65,
      );
    } catch (e) {
      debugPrint('GeminiReceiptService parse error: $e');
      return null;
    }
  }
}
