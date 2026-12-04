import 'package:family_budget_app/core/services/receipt_scanner_service.dart';
import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/core/utils/number_parser.dart';
import 'package:family_budget_app/domain/entities/scanned_receipt.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/auth_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:family_budget_app/presentation/widgets/animated_receipt_scanner.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

enum _ReceiptSaveMode { singleTotal, itemByItem }

/// Fiş tarama akışını başlatır:
/// 1) Kaynak seçici (Kamera / Galeri / Örnek Fiş + Gemini AI ayarı)
/// 2) Tarama (Katman 2 Gemini Vision AI -> otomatik Katman 1 Offline OCR fallback)
/// 3) Fiş Onay & Düzenleme Ekranı (Tek Toplam / Kalem Kalem)
Future<void> showReceiptScannerFlow(
  BuildContext context,
  WidgetRef ref, {
  DateTime? fallbackDate,
  void Function(DateTime savedDate)? onSaved,
}) async {
  final scanner = ref.read(receiptScannerServiceProvider);
  final aiConfigured = await scanner.geminiService.isConfigured();

  if (!context.mounted) return;

  final action = await showModalBottomSheet<String>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) {
      final theme = Theme.of(sheetCtx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  AnimatedReceiptScannerIcon(
                    size: 30,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'scan_receipt'.tr(ref),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'scan_receipt_subtitle'.tr(ref),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (!kIsWeb)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0x223498DB),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      color: AppTheme.investmentColor,
                    ),
                  ),
                  title: Text(
                    'scan_from_camera'.tr(ref),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () => Navigator.pop(sheetCtx, 'camera'),
                ),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: const CircleAvatar(
                  backgroundColor: Color(0x222ECC71),
                  child: Icon(
                    Icons.photo_library_rounded,
                    color: AppTheme.incomeColor,
                  ),
                ),
                title: Text(
                  'scan_from_gallery'.tr(ref),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () => Navigator.pop(sheetCtx, 'gallery'),
              ),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: const CircleAvatar(
                  backgroundColor: Color(0x22F1C40F),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: AppTheme.debtColor,
                  ),
                ),
                title: Text(
                  'scan_demo_receipt'.tr(ref),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () => Navigator.pop(sheetCtx, 'demo'),
              ),
              const Divider(height: 20),
              ListTile(
                dense: true,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Icon(
                  aiConfigured
                      ? Icons.verified_rounded
                      : Icons.vpn_key_outlined,
                  color: aiConfigured
                      ? AppTheme.incomeColor
                      : theme.colorScheme.onSurfaceVariant,
                  size: 20,
                ),
                title: Text(
                  aiConfigured
                      ? 'receipt_ai_active'.tr(ref)
                      : 'receipt_ai_not_set'.tr(ref),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: aiConfigured ? AppTheme.incomeColor : null,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () => Navigator.pop(sheetCtx, 'ai_settings'),
              ),
            ],
          ),
        ),
      );
    },
  );

  if (action == null || !context.mounted) return;

  if (action == 'ai_settings') {
    await _showAiSettingsDialog(context, ref);
    return;
  }

  if (action == 'demo') {
    final demo = scanner.createSampleReceipt(date: fallbackDate);
    if (!context.mounted) return;
    await _openReviewSheet(context, ref, receipt: demo, onSaved: onSaved);
    return;
  }

  final source =
      action == 'camera' ? ImageSource.camera : ImageSource.gallery;
  final picked = await scanner.pickReceiptImage(source);
  if (picked == null || !context.mounted) return;

  // Canlı lazer tarama yükleme göstergesi
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (loadingCtx) {
      final loadingTheme = Theme.of(loadingCtx);
      return PopScope(
        canPop: false,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          content: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedReceiptScannerIcon(
                  size: 64,
                  color: loadingTheme.colorScheme.primary,
                  duration: const Duration(milliseconds: 1450),
                ),
                const SizedBox(height: 16),
                Text(
                  'scanning_receipt'.tr(ref),
                  textAlign: TextAlign.center,
                  style: loadingTheme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  ReceiptScanOutcome outcome;
  try {
    outcome = await scanner.scanImageFile(
      picked,
      fallbackDate: fallbackDate,
    );
  } finally {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  if (!context.mounted) return;

  if (!outcome.isSuccess) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text((outcome.errorKey ?? 'receipt_unreadable').tr(ref)),
        backgroundColor: Colors.orange.shade800,
      ),
    );
    return;
  }

  await _openReviewSheet(
    context,
    ref,
    receipt: outcome.receipt!,
    onSaved: onSaved,
  );
}

Future<void> _showAiSettingsDialog(BuildContext context, WidgetRef ref) async {
  final gemini = ref.read(receiptScannerServiceProvider).geminiService;
  final current = await gemini.getEffectiveApiKey();
  if (!context.mounted) return;

  final controller = TextEditingController(text: current ?? '');
  final saved = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) {
      return AlertDialog(
        title: Text('receipt_ai_settings'.tr(ref)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'receipt_ai_key_desc'.tr(ref),
              style: Theme.of(dialogCtx).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'receipt_ai_key_hint'.tr(ref),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text('cancel'.tr(ref)),
          ),
          FilledButton(
            onPressed: () async {
              await gemini.saveDevApiKey(controller.text);
              if (dialogCtx.mounted) Navigator.pop(dialogCtx, true);
            },
            child: Text('save'.tr(ref)),
          ),
        ],
      );
    },
  );

  if (saved == true && context.mounted) {
    final trimmed = controller.text.trim();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          trimmed.isEmpty
              ? 'receipt_ai_key_cleared'.tr(ref)
              : 'receipt_ai_key_saved'.tr(ref),
        ),
        backgroundColor: AppTheme.incomeColor,
      ),
    );
  }
}

Future<void> _openReviewSheet(
  BuildContext context,
  WidgetRef ref, {
  required ScannedReceipt receipt,
  void Function(DateTime savedDate)? onSaved,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _ReceiptReviewSheet(
      receipt: receipt,
      onSaved: onSaved,
    ),
  );
}

class _ReceiptReviewSheet extends ConsumerStatefulWidget {
  final ScannedReceipt receipt;
  final void Function(DateTime savedDate)? onSaved;

  const _ReceiptReviewSheet({
    required this.receipt,
    this.onSaved,
  });

  @override
  ConsumerState<_ReceiptReviewSheet> createState() =>
      _ReceiptReviewSheetState();
}

class _ReceiptReviewSheetState extends ConsumerState<_ReceiptReviewSheet> {
  late final TextEditingController _merchantController;
  late final TextEditingController _totalController;
  late DateTime _selectedDate;
  late TransactionType _selectedType;
  late List<ReceiptItem> _items;
  _ReceiptSaveMode _saveMode = _ReceiptSaveMode.singleTotal;
  bool _isSaving = false;

  static final NumberFormat _currencyFormatter =
      NumberFormat.currency(locale: 'tr_TR', symbol: '\u20ba');

  @override
  void initState() {
    super.initState();
    _merchantController = TextEditingController(text: widget.receipt.merchant);
    _totalController = TextEditingController(
      text: widget.receipt.totalAmount > 0
          ? widget.receipt.totalAmount.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    _selectedDate = widget.receipt.date;
    _selectedType = widget.receipt.suggestedType;
    _items = List<ReceiptItem>.from(widget.receipt.items);
  }

  @override
  void dispose() {
    _merchantController.dispose();
    _totalController.dispose();
    super.dispose();
  }

  String _sourceLabel() {
    final pct = (widget.receipt.confidence * 100).round();
    return switch (widget.receipt.source) {
      ReceiptScanSource.geminiAi => '${'receipt_source_ai'.tr(ref)} · %$pct',
      ReceiptScanSource.onDeviceOcr =>
        '${'receipt_source_ocr'.tr(ref)} · %$pct',
      ReceiptScanSource.sampleDemo => 'receipt_source_demo'.tr(ref),
    };
  }

  Color _sourceColor() {
    return switch (widget.receipt.source) {
      ReceiptScanSource.geminiAi => AppTheme.investmentColor,
      ReceiptScanSource.onDeviceOcr => AppTheme.incomeColor,
      ReceiptScanSource.sampleDemo => Colors.amber.shade700,
    };
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final auth = ref.read(authProvider);
      final creatorName = auth.activePlan == 'family' ? auth.userName : null;
      final createdBy = auth.userId;
      final notifier = ref.read(transactionProvider.notifier);

      if (_saveMode == _ReceiptSaveMode.itemByItem &&
          _items.any((e) => e.selected)) {
        final selectedItems = _items.where((e) => e.selected).toList();
        final merchantPrefix = _merchantController.text.trim();
        for (final item in selectedItems) {
          final title = merchantPrefix.isNotEmpty
              ? '${item.name} ($merchantPrefix)'
              : item.name;
          await notifier.addTransaction(
            TransactionEntity(
              title: title,
              amount: item.price,
              date: _selectedDate,
              type: _selectedType,
              creatorName: creatorName,
              createdBy: createdBy,
            ),
          );
        }

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${selectedItems.length} ${'receipt_saved_multi'.tr(ref)}',
              ),
              backgroundColor: AppTheme.incomeColor,
            ),
          );
          widget.onSaved?.call(_selectedDate);
        }
        return;
      }

      // Tek Toplam modu (önerilen — fiş kalemleri description içine kaydedilir)
      final merchant = _merchantController.text.trim().isEmpty
          ? 'Alışveriş Fişi'
          : _merchantController.text.trim();
      final total = NumberParser.parseAmount(_totalController.text.trim());
      if (total <= 0) {
        setState(() => _isSaving = false);
        return;
      }

      final breakdown = widget.receipt.buildItemsDescription(_items);

      await notifier.addTransaction(
        TransactionEntity(
          title: merchant,
          amount: total,
          date: _selectedDate,
          type: _selectedType,
          description: breakdown,
          creatorName: creatorName,
          createdBy: createdBy,
        ),
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('receipt_saved_single'.tr(ref)),
            backgroundColor: AppTheme.incomeColor,
          ),
        );
        widget.onSaved?.call(_selectedDate);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedCount = _items.where((e) => e.selected).length;
    final selectedSum = _items
        .where((e) => e.selected)
        .fold<double>(0, (acc, e) => acc + e.price);
    final sourceColor = _sourceColor();

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.55,
        maxChildSize: 0.95,
        builder: (context, scrollController) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                  child: Row(
                    children: [
                      Text(
                        'receipt_review_title'.tr(ref),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: sourceColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: sourceColor.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          _sourceLabel(),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: sourceColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    children: [
                      // ── Mağaza & Tutar ──────────────────────────────────
                      TextField(
                        controller: _merchantController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: 'receipt_merchant'.tr(ref),
                          prefixIcon: const Icon(Icons.storefront_outlined),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _totalController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: 'receipt_total'.tr(ref),
                                prefixIcon:
                                    const Icon(Icons.payments_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _selectedDate,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null && mounted) {
                                setState(() {
                                  _selectedDate = DateTime(
                                    picked.year,
                                    picked.month,
                                    picked.day,
                                    _selectedDate.hour,
                                    _selectedDate.minute,
                                  );
                                });
                              }
                            },
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: Text(
                              DateFormat('dd.MM.yyyy').format(_selectedDate),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // ── İşlem Türü ──────────────────────────────────────
                      SegmentedButton<TransactionType>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: TransactionType.expense,
                            label: Text('expense'.tr(ref)),
                          ),
                          ButtonSegment(
                            value: TransactionType.income,
                            label: Text('income'.tr(ref)),
                          ),
                          ButtonSegment(
                            value: TransactionType.debt,
                            label: Text('debt'.tr(ref)),
                          ),
                          ButtonSegment(
                            value: TransactionType.investment,
                            label: Text('investment'.tr(ref)),
                          ),
                        ],
                        selected: {_selectedType},
                        onSelectionChanged: (sel) {
                          setState(() => _selectedType = sel.first);
                        },
                      ),

                      // ── Kayıt Modu (Tek Toplam vs Kalem Kalem) ──────────
                      if (_items.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        SegmentedButton<_ReceiptSaveMode>(
                          showSelectedIcon: false,
                          segments: [
                            ButtonSegment(
                              value: _ReceiptSaveMode.singleTotal,
                              icon: const Icon(Icons.receipt_outlined, size: 16),
                              label: Text('receipt_save_single'.tr(ref)),
                            ),
                            ButtonSegment(
                              value: _ReceiptSaveMode.itemByItem,
                              icon: const Icon(Icons.checklist_rounded, size: 16),
                              label: Text('receipt_save_items'.tr(ref)),
                            ),
                          ],
                          selected: {_saveMode},
                          onSelectionChanged: (sel) {
                            setState(() => _saveMode = sel.first);
                          },
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _saveMode == _ReceiptSaveMode.singleTotal
                              ? 'receipt_single_hint'.tr(ref)
                              : 'receipt_items_hint'.tr(ref),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],

                      // ── Fiş Kalemleri Listesi ───────────────────────────
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Text(
                            'receipt_items_title'.tr(ref),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          if (_items.isNotEmpty)
                            Text(
                              '$selectedCount/${_items.length} · ${_currencyFormatter.format(selectedSum)}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_items.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'receipt_no_items'.tr(ref),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        ...List.generate(_items.length, (idx) {
                          final item = _items[idx];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 6),
                            child: CheckboxListTile(
                              dense: true,
                              value: item.selected,
                              onChanged: (val) {
                                setState(() {
                                  _items[idx] =
                                      item.copyWith(selected: val ?? true);
                                });
                              },
                              title: Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: item.quantity != 1
                                  ? Text(
                                      '${item.quantity % 1 == 0 ? item.quantity.toInt() : item.quantity}x',
                                    )
                                  : null,
                              secondary: Text(
                                _currencyFormatter.format(item.price),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.expenseColor,
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),

                // ── Alt Kaydet Butonu ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isSaving ? null : _save,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(
                        _saveMode == _ReceiptSaveMode.itemByItem &&
                                selectedCount > 0
                            ? '${'save'.tr(ref)} ($selectedCount)'
                            : 'save'.tr(ref),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
