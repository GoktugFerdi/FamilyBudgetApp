import 'package:family_budget_app/domain/entities/draft_transaction.dart';
import 'package:flutter/foundation.dart';

/// Türk bankalarından gelen bildirimleri Regex ile ayrıştırır.
///
/// Desteklenen format örnekleri:
///   "1.234,56 TL tutarında harcama yapıldı."                (Garanti BBVA)
///   "Hesabınızdan 500,00 TL gönderildi. Alıcı: Market"      (İş Bankası)
///   "Kartınızdan 89,90TL harcama - Starbucks"               (Ziraat)
///   "Ödemeniz: ₺250,00 MIGROS"                              (Yapı Kredi)
///   "Hesabınıza 3.000 TL yatırıldı."                        (Alacaklanma)
class NotificationParserService {
  NotificationParserService._();

  // ─── Tutar Regex ──────────────────────────────────────────────────────────
  // 1.234,56 TL  |  1234,56TL  |  ₺1.234,56  |  1234 TL
  static final _amountRegex = RegExp(
    r'(?:₺\s*)?(\d{1,3}(?:[.]\d{3})*(?:[,]\d{1,2})?|\d+(?:[,]\d{1,2})?)\s*(?:TL|₺)',
    caseSensitive: false,
  );

  // ─── Finansal Anahtar Kelimeler ───────────────────────────────────────────
  // Bu kelimelerden biri yoksa bildirim finansal değil — drop et.
  static const _financialKeywords = [
    'tl', '₺', 'harcama', 'odeme', 'ödeme', 'islem', 'işlem',
    'hesabiniza', 'hesabınıza', 'hesabinizdan', 'hesabınızdan',
    'borclandirildi', 'borçlandırıldı', 'alacaklandirildi',
    'gonderildi', 'gönderildi', 'yatirildi', 'yatırıldı',
    'kredi karti', 'kredi kartı', 'kartinizdan', 'kartınızdan',
  ];

  // ─── Bilinen Banka Paketleri ──────────────────────────────────────────────
  // İzin listesi — sadece bu paketlerden gelen bildirimler kabul edilir.
  static const _trustedPackages = {
    'com.garantibbva.retailapp',
    'com.isbankasi.mobilebanking',
    'com.ziraat.ziraatmobil',
    'com.akbank.android.apps.akbank',
    'com.yapikredimobile',
    'tr.com.denizbank.mobildeniz',
    'com.halkbank.mobilebank',
    'com.vkb.mobile',
    'com.ingbank.ing',
    'com.teb.mobilebanking',
    'com.qnbfinansbank.enpara',
    'com.odea.odeabank',
    'com.papara.app',
  };

  /// Ana ayrıştırma metodu. `null` döndürmesi = finansal değil veya güvenilmez kaynak.
  static DraftTransaction? parse({
    required String title,
    required String body,
    required String packageName,
    required String notificationId,
  }) {
    // 1. Paket izin listesi kontrolü
    if (!_trustedPackages.contains(packageName)) {
      debugPrint('[Parser] Guvenilmez paket, atlanıyor: $packageName');
      return null;
    }

    final fullText = '$title $body'.toLowerCase();

    // 2. Finansal anahtar kelime kontrolü
    final isFinancial = _financialKeywords.any(
      (kw) => fullText.contains(kw),
    );
    if (!isFinancial) {
      debugPrint('[Parser] Finansal kelime bulunamadi, atlanıyor.');
      return null;
    }

    // 3. Tutar çıkar
    final amountMatch = _amountRegex.firstMatch('$title $body');
    if (amountMatch == null) {
      debugPrint('[Parser] Tutar bulunamadi: $body');
      return null;
    }

    final rawAmount = amountMatch.group(1)!
        .replaceAll('.', '') // Binler ayracını kaldır: 1.234 → 1234
        .replaceAll(',', '.'); // Ondalık: 56 → .56
    final amount = double.tryParse(rawAmount);
    if (amount == null || amount <= 0) return null;

    // 4. Mağaza/kurum adını çıkarmaya çalış
    // "Market: Migros", "Alıcı: Migros", "- Starbucks" gibi pattern'leri ara
    String? merchant;
    final merchantPatterns = [
      RegExp(r'(?:market|magaza|mağaza|alici|alıcı|kurum|isyeri|işyeri|üye\s*işyeri)\s*[:]\s*(.+)',
          caseSensitive: false),
      RegExp(r'-\s+([A-Z][A-Za-z\s]{2,20})(?:\s|$)'),
    ];
    for (final pattern in merchantPatterns) {
      final m = pattern.firstMatch('$title $body');
      if (m != null) {
        merchant = m.group(1)?.trim();
        if (merchant != null && merchant.length > 30) merchant = null;
        break;
      }
    }
    // Fallback: bildirim başlığı (uygulama adı genelde banka adıdır)
    merchant ??= title.isNotEmpty ? title : null;

    return DraftTransaction(
      id: notificationId,
      amount: amount,
      merchant: merchant,
      date: DateTime.now(),
      rawText: '$title: $body',
      sourcePkg: packageName,
    );
  }
}
