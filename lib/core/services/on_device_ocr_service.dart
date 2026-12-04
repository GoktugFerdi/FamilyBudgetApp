import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Katman 1 — Cihaz içi (offline, $0) Google ML Kit OCR servisi.
/// Android ve iOS'ta yerel olarak çalışır; Web/Masaüstünde güvenle null döner.
class OnDeviceOcrService {
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Verilen yerel görüntü dosya yolundan ham metni çıkarır.
  Future<String?> recognizeTextFromPath(String imagePath) async {
    if (!isSupported || imagePath.isEmpty) return null;

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognized = await recognizer.processImage(inputImage);
      final text = recognized.text.trim();
      return text.isEmpty ? null : text;
    } catch (e) {
      debugPrint('OnDeviceOcrService error: $e');
      return null;
    } finally {
      await recognizer.close();
    }
  }
}
