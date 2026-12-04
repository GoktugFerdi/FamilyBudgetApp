import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:intl/intl.dart';

enum ReceiptScanSource { geminiAi, onDeviceOcr, sampleDemo }

class ReceiptItem {
  final String name;
  final double price;
  final double quantity;
  final bool selected;

  const ReceiptItem({
    required this.name,
    required this.price,
    this.quantity = 1,
    this.selected = true,
  });

  ReceiptItem copyWith({
    String? name,
    double? price,
    double? quantity,
    bool? selected,
  }) {
    return ReceiptItem(
      name: name ?? this.name,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      selected: selected ?? this.selected,
    );
  }

  String toFormattedLine() {
    final fmt = NumberFormat.currency(locale: 'tr_TR', symbol: '\u20ba');
    final qtyText = quantity != 1
        ? ' (${quantity % 1 == 0 ? quantity.toInt() : quantity}x)'
        : '';
    return '$name$qtyText · ${fmt.format(price)}';
  }
}

class ScannedReceipt {
  final String merchant;
  final DateTime date;
  final double totalAmount;
  final TransactionType suggestedType;
  final List<ReceiptItem> items;
  final ReceiptScanSource source;
  final double confidence;
  final String? rawText;

  const ScannedReceipt({
    required this.merchant,
    required this.date,
    required this.totalAmount,
    this.suggestedType = TransactionType.expense,
    this.items = const [],
    required this.source,
    this.confidence = 0.0,
    this.rawText,
  });

  /// Seçili ürün kalemlerini okunabilir ve Geçmiş İşlemler aramasında
  /// bulunabilir bir metin dökümüne çevirir.
  String? buildItemsDescription([List<ReceiptItem>? overrideItems]) {
    final list = (overrideItems ?? items).where((e) => e.selected).toList();
    if (list.isEmpty) return null;
    return list.map((e) => '• ${e.toFormattedLine()}').join('\n');
  }
}
