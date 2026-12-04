import 'package:family_budget_app/core/localization/app_translations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TR ve EN çeviri haritaları birebir aynı anahtarlara sahiptir', () {
    final trKeys = AppTranslations.translations['tr']!.keys.toSet();
    final enKeys = AppTranslations.translations['en']!.keys.toSet();

    final missingInEn = trKeys.difference(enKeys);
    final missingInTr = enKeys.difference(trKeys);

    expect(missingInEn, isEmpty, reason: 'EN haritasında eksik anahtarlar: $missingInEn');
    expect(missingInTr, isEmpty, reason: 'TR haritasında eksik anahtarlar: $missingInTr');
  });
}
