import 'package:family_budget_app/domain/entities/scanned_receipt.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';

/// Katman 1 — Cihaz içi (offline, $0) Türkçe market/POS fişi ayrıştırıcı motoru.
/// BİM, A101, Migros, Şok, CarrefourSA, kafe ve e-Arşiv yazarkasa (ÖKC) fiş
/// formatlarını analiz ederek mağaza, tarih, genel toplam ve kalemleri çıkarır.
class TurkishReceiptParser {
  static const Map<String, String> _knownMerchants = {
    'MIGROS': 'Migros',
    'MİGROS': 'Migros',
    'BIM': 'BİM',
    'BİM': 'BİM',
    'BIRLESIK MAGAZALAR': 'BİM',
    'BİRLEŞİK MAĞAZALAR': 'BİM',
    'A101': 'A101',
    'YENI MAGAZACILIK': 'A101',
    'YENİ MAĞAZACILIK': 'A101',
    'SOK MARKET': 'ŞOK Market',
    'ŞOK MARKET': 'ŞOK Market',
    'SOK ': 'ŞOK Market',
    'CARREFOUR': 'CarrefourSA',
    'FILE MARKET': 'File Market',
    'FİLE MARKET': 'File Market',
    'HAKMAR': 'Hakmar',
    'TARIM KREDI': 'Tarım Kredi Market',
    'TARIM KREDİ': 'Tarım Kredi Market',
    'MACROCENTER': 'Macrocenter',
    'STARBUCKS': 'Starbucks',
    'KAHVE DUNYASI': 'Kahve Dünyası',
    'KAHVE DÜNYASI': 'Kahve Dünyası',
    'ESPRESSOLAB': 'EspressoLab',
    'OPET': 'Opet',
    'SHELL': 'Shell',
    'PETROL OFISI': 'Petrol Ofisi',
    'PETROL OFİSİ': 'Petrol Ofisi',
    'LC WAIKIKI': 'LC Waikiki',
    'DECATHLON': 'Decathlon',
    'WATSONS': 'Watsons',
    'GRATIS': 'Gratis',
    'GRATİS': 'Gratis',
    'ROSSMANN': 'Rossmann',
    'TEKNOSA': 'Teknosa',
    'MEDIAMARKT': 'MediaMarkt',
    'IKEA': 'IKEA',
    'KOCTAS': 'Koçtaş',
    'KOÇTAŞ': 'Koçtaş',
    'ECZANE': 'Eczane',
  };

  static const List<String> _merchantNoiseKeywords = [
    'HOSGELDINIZ',
    'HOŞGELDİNİZ',
    'E-ARSIV',
    'E-ARŞİV',
    'FATURA',
    'BILGI FISI',
    'BİLGİ FİŞİ',
    'MALI DEGERI',
    'MALİ DEĞERİ',
    'VKN',
    'TCKN',
    'MERSIS',
    'MERSİS',
    'TEL:',
    'TELEFON',
    'TARIH',
    'TARİH',
    'SAAT',
    'FIS NO',
    'FİŞ NO',
    'MAGAZA',
    'MAĞAZA',
    'SUBE',
    'ŞUBE',
    'ADRES',
    'VERGI',
    'VERGİ',
    'VD.',
    'V.D.',
  ];

  static const List<String> _nonItemKeywords = [
    'TOPLAM',
    'TOP ',
    'TOPKDV',
    'KDV',
    'ARA TOP',
    'GENEL',
    'ODENECEK',
    'ÖDENECEK',
    'KREDI',
    'KREDİ',
    'NAKIT',
    'NAKİT',
    'PARA USTU',
    'PARA ÜSTÜ',
    'KART',
    'BANKA',
    'ONAY',
    'ISLEM',
    'İŞLEM',
    'FIS NO',
    'FİŞ NO',
    'TARIH',
    'TARİH',
    'SAAT',
    'MERSIS',
    'MERSİS',
    'VKN',
    'TCKN',
    'INDIRIM',
    'İNDİRİM',
    'KAMPANYA',
    'POS ',
    'EKU ',
    'EKÜ ',
    'Z NO',
    'TESEK',
    'TEŞEK',
  ];

  static final RegExp _priceRegex = RegExp(
    r'[\*\+]?\s*(\d{1,3}(?:[.,]\d{3})*[.,]\d{2})\s*(?:TL|₺)?',
    caseSensitive: false,
  );

  static final RegExp _dateRegex = RegExp(
    r'\b(0?[1-9]|[12]\d|3[01])[./-](0?[1-9]|1[0-2])[./-](20\d{2}|\d{2})\b',
  );

  static final RegExp _timeRegex = RegExp(
    r'\b([01]?\d|2[0-3]):([0-5]\d)\b',
  );

  static final RegExp _qtyLineRegex = RegExp(
    r'^\s*(\d+(?:[.,]\d+)?)\s*(?:(?:AD(?:ET)?|KG|GR|LT)\s*[xX\*]|[xX])\s*(\d+[.,]\d{2})\b',
    caseSensitive: false,
  );

  /// Ham OCR metninden yapılandırılmış [ScannedReceipt] üretir.
  static ScannedReceipt parse(
    String rawText, {
    DateTime? fallbackDate,
  }) {
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final merchant = _extractMerchant(lines);
    final date = _extractDate(lines, fallbackDate ?? DateTime.now());
    final items = _extractItems(lines);
    final total = _extractTotal(lines, items);

    double confidence = 0.0;
    if (merchant != 'Alışveriş Fişi') confidence += 0.25;
    if (total > 0) confidence += 0.45;
    if (_hasExplicitDate(lines)) confidence += 0.15;
    if (items.isNotEmpty) confidence += 0.15;

    return ScannedReceipt(
      merchant: merchant,
      date: date,
      totalAmount: total,
      suggestedType: TransactionType.expense,
      items: items,
      source: ReceiptScanSource.onDeviceOcr,
      confidence: confidence.clamp(0.0, 1.0),
      rawText: rawText,
    );
  }

  /// Türkçe ve uluslararası fiyat gösterimlerini double'a çevirir.
  /// Örn: "1.245,80" -> 1245.80, "42,50" -> 42.50, "42.50" -> 42.50.
  static double? parseTurkishPrice(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9.,]'), '');
    if (cleaned.isEmpty) return null;

    final hasComma = cleaned.contains(',');
    final hasDot = cleaned.contains('.');

    String normalized;
    if (hasComma && hasDot) {
      // Hangisi sonradan geliyorsa o ondalık ayraçtır
      if (cleaned.lastIndexOf(',') > cleaned.lastIndexOf('.')) {
        normalized = cleaned.replaceAll('.', '').replaceAll(',', '.');
      } else {
        normalized = cleaned.replaceAll(',', '');
      }
    } else if (hasComma) {
      normalized = cleaned.replaceAll(',', '.');
    } else {
      normalized = cleaned;
    }

    final val = double.tryParse(normalized);
    if (val == null || val <= 0 || val > 10000000) return null;
    return val;
  }

  static String _normalizeUpper(String input) {
    return input
        .toUpperCase()
        .replaceAll('İ', 'I')
        .replaceAll('Ş', 'S')
        .replaceAll('Ğ', 'G')
        .replaceAll('Ü', 'U')
        .replaceAll('Ö', 'O')
        .replaceAll('Ç', 'C');
  }

  static String _extractMerchant(List<String> lines) {
    // 1. Önce ilk 8 satırda bilinen Türk zincirlerini ara
    final topLines = lines.take(8).toList();
    for (final line in topLines) {
      final upper = _normalizeUpper(line);
      for (final entry in _knownMerchants.entries) {
        if (upper.contains(_normalizeUpper(entry.key))) {
          return entry.value;
        }
      }
    }

    // 2. Bilinmeyen mağaza: gürültüsüz ilk anlamlı başlık satırını al
    for (final line in topLines) {
      final upper = _normalizeUpper(line);
      if (line.length < 3) continue;
      if (!RegExp(r'[A-Za-zÇĞİÖŞÜçğıöşü]{3,}').hasMatch(line)) continue;
      final isNoise = _merchantNoiseKeywords.any(
        (kw) => upper.contains(_normalizeUpper(kw)),
      );
      if (isNoise) continue;
      if (_priceRegex.hasMatch(line) || _dateRegex.hasMatch(line)) continue;
      return _toReadableTitle(line);
    }

    return 'Alışveriş Fişi';
  }

  static String _toReadableTitle(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.length > 36) {
      return cleaned.substring(0, 36).trim();
    }
    return cleaned;
  }

  static bool _hasExplicitDate(List<String> lines) {
    return lines.any(_dateRegex.hasMatch);
  }

  static DateTime _extractDate(List<String> lines, DateTime fallback) {
    DateTime? foundDate;
    int hour = fallback.hour;
    int minute = fallback.minute;

    for (final line in lines) {
      final dateMatch = _dateRegex.firstMatch(line);
      if (dateMatch != null && foundDate == null) {
        final day = int.tryParse(dateMatch.group(1)!);
        final month = int.tryParse(dateMatch.group(2)!);
        var year = int.tryParse(dateMatch.group(3)!);
        if (year != null && year < 100) year += 2000;
        if (day != null &&
            month != null &&
            year != null &&
            year >= 2000 &&
            year <= 2100) {
          foundDate = DateTime(year, month, day);
        }
      }

      final timeMatch = _timeRegex.firstMatch(line);
      if (timeMatch != null) {
        final h = int.tryParse(timeMatch.group(1)!);
        final m = int.tryParse(timeMatch.group(2)!);
        if (h != null && m != null) {
          hour = h;
          minute = m;
        }
      }
    }

    if (foundDate == null) return fallback;
    return DateTime(foundDate.year, foundDate.month, foundDate.day, hour, minute);
  }

  static double _extractTotal(List<String> lines, List<ReceiptItem> items) {
    // Öncelik sırasıyla genel toplam anahtar kelimeleri (TOPKDV / KDV hariç!)
    const totalKeywords = [
      'GENEL TOPLAM',
      'ODENECEK',
      'TOPLAM',
      'TOP ',
      'KREDI KARTI',
      'NAKIT',
    ];

    for (final kw in totalKeywords) {
      // Fişin altından yukarı doğru ara (genel toplam her zaman alttadır)
      for (int i = lines.length - 1; i >= 0; i--) {
        final upper = _normalizeUpper(lines[i]);
        if (upper.contains('KDV') || upper.contains('ARA TOP')) continue;
        if (!upper.contains(kw)) continue;

        final sameLinePrice = _lastPriceInLine(lines[i]);
        if (sameLinePrice != null) return sameLinePrice;

        // Birçok Türk POS cihazı tutarı hemen alt satıra basar
        if (i + 1 < lines.length) {
          final nextLinePrice = _lastPriceInLine(lines[i + 1]);
          if (nextLinePrice != null) return nextLinePrice;
        }
      }
    }

    // Fallback 1: Çıkarılan kalemlerin toplamı
    if (items.isNotEmpty) {
      final sum = items.fold<double>(0, (acc, item) => acc + item.price);
      if (sum > 0) return double.parse(sum.toStringAsFixed(2));
    }

    // Fallback 2: Fişteki en büyük makul fiyat
    double maxFound = 0;
    for (final line in lines) {
      final upper = _normalizeUpper(line);
      if (upper.contains('KDV') || upper.contains('PARA USTU')) continue;
      final p = _lastPriceInLine(line);
      if (p != null && p > maxFound) maxFound = p;
    }
    return maxFound;
  }

  static List<ReceiptItem> _extractItems(List<String> lines) {
    final items = <ReceiptItem>[];
    double pendingQty = 1;

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final upper = _normalizeUpper(line);

      // Adet satırı mı? (Örn: "2 AD X 21,25")
      final qtyMatch = _qtyLineRegex.firstMatch(line);
      if (qtyMatch != null &&
          !RegExp(r'[A-Za-zÇĞİÖŞÜçğıöşü]{5,}').hasMatch(
            line.replaceAll(_qtyLineRegex, ''),
          )) {
        pendingQty = parseTurkishPrice(qtyMatch.group(1)!) ??
            double.tryParse(qtyMatch.group(1)!.replaceAll(',', '.')) ??
            1;
        continue;
      }

      // Özet / vergi / ödeme satırlarını atla
      final isNonItem = _nonItemKeywords.any(
        (kw) => upper.contains(_normalizeUpper(kw)),
      );
      if (isNonItem) {
        pendingQty = 1;
        continue;
      }

      final priceMatch = _lastPriceMatch(line);
      if (priceMatch == null) continue;

      final price = parseTurkishPrice(priceMatch.group(1)!);
      if (price == null) continue;

      // Ürün adını fiyat ve %KDV etiketlerinden temizle
      var namePart = line.substring(0, priceMatch.start).trim();
      namePart = namePart
          .replaceAll(RegExp(r'%\s*\d{1,2}\b'), '')
          .replaceAll(RegExp(r'[\*\+]+$'), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();

      if (namePart.length < 2 || !RegExp(r'[A-Za-zÇĞİÖŞÜçğıöşü]').hasMatch(namePart)) {
        // Ürün adı bir üst satırda olabilir
        if (i > 0) {
          final prev = lines[i - 1];
          final prevUpper = _normalizeUpper(prev);
          final prevIsNoise = _nonItemKeywords.any(
            (kw) => prevUpper.contains(_normalizeUpper(kw)),
          );
          if (!prevIsNoise &&
              !_priceRegex.hasMatch(prev) &&
              !_qtyLineRegex.hasMatch(prev) &&
              RegExp(r'[A-Za-zÇĞİÖŞÜçğıöşü]{2,}').hasMatch(prev)) {
            namePart = prev.trim();
          }
        }
      }

      if (namePart.length >= 2) {
        items.add(
          ReceiptItem(
            name: _toReadableTitle(namePart),
            price: price,
            quantity: pendingQty,
          ),
        );
      }
      pendingQty = 1;
    }

    return items;
  }

  static RegExpMatch? _lastPriceMatch(String line) {
    final matches = _priceRegex.allMatches(line).toList();
    if (matches.isEmpty) return null;
    return matches.last;
  }

  static double? _lastPriceInLine(String line) {
    final m = _lastPriceMatch(line);
    if (m == null) return null;
    return parseTurkishPrice(m.group(1)!);
  }
}
