import 'package:family_budget_app/core/services/gemini_receipt_service.dart';
import 'package:family_budget_app/core/services/turkish_receipt_parser.dart';
import 'package:family_budget_app/domain/entities/scanned_receipt.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TurkishReceiptParser — Gerçek Türk Market Fişleri', () {
    test('BİM fişinde TOPKDV tuzağına düşmeden GENEL TOPLAM, mağaza, tarih ve kalemleri çıkarır', () {
      const bimOcrText = '''
BIM BIRLESIK MAGAZALAR A.S.
ATASEHIR SUBESI
TARIH : 14.11.2026
SAAT  : 15:42
FIS NO: 0142
DOST SUT 1L %01 *34,50
2 AD X 15,00
EKMEK TAM BUGDAY %01 *30,00
YUMURTA 15LI %01 *98,00
TOPKDV *1,63
TOPLAM
*162,50
KREDI KARTI *162,50
''';

      final parsed = TurkishReceiptParser.parse(bimOcrText);

      expect(parsed.merchant, 'BİM');
      expect(parsed.date.year, 2026);
      expect(parsed.date.month, 11);
      expect(parsed.date.day, 14);
      expect(parsed.date.hour, 15);
      expect(parsed.date.minute, 42);
      // TOPKDV (1.63) değil gerçek TOPLAM (162.50) alınmalı
      expect(parsed.totalAmount, 162.50);
      expect(parsed.items.length, 3);
      expect(parsed.items[1].quantity, 2);
      expect(parsed.confidence, greaterThanOrEqualTo(0.85));
    });

    test('Migros fişinde binlik ayraçlı (1.245,80) tutarı doğru okur', () {
      const migrosOcrText = '''
HOSGELDINIZ
MIGROS TICARET A.S.
VKN: 6220529513
03/12/2026 19:10
ZEYTINYAGI 2L %01 580,00
DETERJAN 5KG %20 420,80
KAHVE 500G %01 245,00
TOPLAM KDV 76,50
GENEL TOPLAM 1.245,80 TL
''';

      final parsed = TurkishReceiptParser.parse(migrosOcrText);

      expect(parsed.merchant, 'Migros');
      expect(parsed.totalAmount, 1245.80);
      expect(parsed.date.day, 3);
      expect(parsed.date.month, 12);
      expect(parsed.items.length, 3);

      final desc = parsed.buildItemsDescription();
      expect(desc, isNotNull);
      expect(desc!.toLowerCase(), contains('zeytinyagi'));
    });

    test('parseTurkishPrice farklı TL formatlarını doğru çevirir', () {
      expect(TurkishReceiptParser.parseTurkishPrice('*42,50'), 42.50);
      expect(TurkishReceiptParser.parseTurkishPrice('1.245,80 TL'), 1245.80);
      expect(TurkishReceiptParser.parseTurkishPrice('845.50'), 845.50);
      expect(TurkishReceiptParser.parseTurkishPrice('12.500,00₺'), 12500.0);
    });
  });

  group('GeminiReceiptService — Structured JSON Ayrıştırma', () {
    test('Gemini JSON çıktısını (code fence olsa bile) eksiksiz ayrıştırır', () {
      const rawGeminiJson = '''
```json
{
  "merchant": "CarrefourSA",
  "date": "2026-12-04",
  "total": 315.75,
  "suggestedType": "expense",
  "items": [
    {"name": "Süt 1L", "quantity": 2, "price": 85.00},
    {"name": "Peynir 500g", "quantity": 1, "price": 145.75},
    {"name": "Elma 1kg", "quantity": 1, "price": 85.00}
  ]
}
```
''';

      final parsed = GeminiReceiptService.parseStructuredJson(rawGeminiJson);
      expect(parsed, isNotNull);
      expect(parsed!.source, ReceiptScanSource.geminiAi);
      expect(parsed.merchant, 'CarrefourSA');
      expect(parsed.totalAmount, 315.75);
      expect(parsed.suggestedType, TransactionType.expense);
      expect(parsed.items.length, 3);
      expect(parsed.date.year, 2026);
      expect(parsed.date.month, 12);
      expect(parsed.date.day, 4);
    });
  });
}
