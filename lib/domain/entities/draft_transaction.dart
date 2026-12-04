/// Banka bildirimlerinden otomatik parse edilen taslak işlem.
/// Kullanıcı onaylamadan Firestore'a yazılmaz.
class DraftTransaction {
  final String id;
  final double amount;
  final String? merchant; // Kurum / Mağaza adı
  final DateTime date;
  final String rawText; // Orijinal bildirim metni (debug için)
  final String sourcePkg; // Hangi uygulamadan geldi (e.g. com.garanti)

  const DraftTransaction({
    required this.id,
    required this.amount,
    this.merchant,
    required this.date,
    required this.rawText,
    required this.sourcePkg,
  });

  DraftTransaction copyWith({
    String? id,
    double? amount,
    String? merchant,
    DateTime? date,
    String? rawText,
    String? sourcePkg,
  }) {
    return DraftTransaction(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      merchant: merchant ?? this.merchant,
      date: date ?? this.date,
      rawText: rawText ?? this.rawText,
      sourcePkg: sourcePkg ?? this.sourcePkg,
    );
  }
}
