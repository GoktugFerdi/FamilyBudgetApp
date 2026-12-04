import 'package:family_budget_app/core/services/gemini_receipt_service.dart';
import 'package:family_budget_app/core/services/on_device_ocr_service.dart';
import 'package:family_budget_app/core/services/turkish_receipt_parser.dart';
import 'package:family_budget_app/domain/entities/scanned_receipt.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

final geminiReceiptServiceProvider = Provider<GeminiReceiptService>((ref) {
  return GeminiReceiptService();
});

final onDeviceOcrServiceProvider = Provider<OnDeviceOcrService>((ref) {
  return OnDeviceOcrService();
});

final receiptScannerServiceProvider = Provider<ReceiptScannerService>((ref) {
  return ReceiptScannerService(
    geminiService: ref.watch(geminiReceiptServiceProvider),
    ocrService: ref.watch(onDeviceOcrServiceProvider),
  );
});

class ReceiptScanOutcome {
  final ScannedReceipt? receipt;
  final String? errorKey;

  const ReceiptScanOutcome({this.receipt, this.errorKey});

  bool get isSuccess => receipt != null;
}

/// 2 Katmanlı Hibrit Akıllı Fiş Tarama Orkestratörü.
/// 1. Gemini AI anahtarı/proxy yapılandırılmışsa önce Katman 2 (Gemini 2.5 Flash Vision) çalışır.
/// 2. Hata, internet yokluğu veya anahtarsız kullanımda otomatik olarak
///    Katman 1 (Cihaz İçi ML Kit OCR + TurkishReceiptParser) devreye girer.
class ReceiptScannerService {
  final GeminiReceiptService geminiService;
  final OnDeviceOcrService ocrService;
  final ImagePicker _picker;

  ReceiptScannerService({
    required this.geminiService,
    required this.ocrService,
    ImagePicker? picker,
  }) : _picker = picker ?? ImagePicker();

  bool get supportsOnDeviceOcr => ocrService.isSupported;

  Future<XFile?> pickReceiptImage(ImageSource source) {
    return _picker.pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1600,
      imageQuality: 82,
    );
  }

  Future<ReceiptScanOutcome> scanImageFile(
    XFile file, {
    DateTime? fallbackDate,
    bool preferAi = true,
  }) async {
    final bytes = await file.readAsBytes();
    final mimeType = _inferMimeType(file.name);

    // Katman 2: Gemini Vision AI (yapılandırılmışsa)
    if (preferAi && await geminiService.isConfigured()) {
      final aiResult = await geminiService.analyzeReceiptImage(
        imageBytes: bytes,
        mimeType: mimeType,
        fallbackDate: fallbackDate,
      );
      if (aiResult != null && aiResult.totalAmount > 0) {
        return ReceiptScanOutcome(receipt: aiResult);
      }
    }

    // Katman 1: Cihaz içi ücretsiz ML Kit OCR + TurkishReceiptParser (Fallback / Offline)
    if (ocrService.isSupported) {
      final rawText = await ocrService.recognizeTextFromPath(file.path);
      if (rawText != null && rawText.isNotEmpty) {
        final parsed = TurkishReceiptParser.parse(
          rawText,
          fallbackDate: fallbackDate,
        );
        return ReceiptScanOutcome(receipt: parsed);
      }
      return const ReceiptScanOutcome(errorKey: 'receipt_unreadable');
    }

    // Web'de anahtar yoksa kullanıcıya net bilgi ver
    return const ReceiptScanOutcome(errorKey: 'receipt_web_needs_ai');
  }

  /// Web önizlemede ve ilk keşifte akışı anında test etmek için gerçekçi örnek fiş.
  ScannedReceipt createSampleReceipt({DateTime? date}) {
    final d = date ?? DateTime.now();
    return ScannedReceipt(
      merchant: 'Migros',
      date: d,
      totalAmount: 428.50,
      suggestedType: TransactionType.expense,
      source: ReceiptScanSource.sampleDemo,
      confidence: 0.98,
      items: const [
        ReceiptItem(name: 'Tam Yağlı Süt 1L', quantity: 2, price: 89.00),
        ReceiptItem(name: 'Gezen Tavuk Yumurta 15li', quantity: 1, price: 112.50),
        ReceiptItem(name: 'Tam Buğday Ekmek', quantity: 1, price: 28.00),
        ReceiptItem(name: 'Süzme Peynir 500g', quantity: 1, price: 134.00),
        ReceiptItem(name: 'Muz Yerli 1kg', quantity: 1, price: 65.00),
      ],
    );
  }

  String _inferMimeType(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
