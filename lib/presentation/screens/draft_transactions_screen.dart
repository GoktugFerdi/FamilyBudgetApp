import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/auth_provider.dart';
import 'package:family_budget_app/presentation/providers/draft_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class DraftTransactionsScreen extends ConsumerWidget {
  const DraftTransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drafts = ref.watch(draftProvider);
    final formatter =
        NumberFormat.currency(locale: 'tr_TR', symbol: '\u20ba');
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('auto_added'.tr(ref)),
        elevation: 0,
        actions: [
          if (drafts.isNotEmpty)
            TextButton(
              onPressed: () => ref.read(draftProvider.notifier).clearAll(),
              child: Text('reject'.tr(ref) + ' All'),
            ),
        ],
      ),
      body: drafts.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 64,
                    color: theme.colorScheme.outlineVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'no_drafts'.tr(ref),
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'pending_review'.tr(ref),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Bilgi bandı
                Container(
                  width: double.infinity,
                  color: theme.colorScheme.primaryContainer,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${drafts.length} adet taslak onayınızı bekliyor.',
                          style: TextStyle(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: drafts.length,
                    itemBuilder: (context, index) {
                      final draft = drafts[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Tutar + Kaynak
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color:
                                          theme.colorScheme.errorContainer,
                                      borderRadius:
                                          BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      formatter.format(draft.amount),
                                      style: TextStyle(
                                        color: theme.colorScheme
                                            .onErrorContainer,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Chip(
                                    avatar: const Icon(Icons.notification_important_outlined,
                                        size: 16),
                                    label: Text(
                                      _friendlyPkg(draft.sourcePkg),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    padding: EdgeInsets.zero,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              // Mağaza + Tarih
                              if (draft.merchant != null)
                                Row(
                                  children: [
                                    const Icon(Icons.store_outlined,
                                        size: 16),
                                    const SizedBox(width: 4),
                                    Text(draft.merchant!),
                                  ],
                                ),
                              Row(
                                children: [
                                  const Icon(Icons.access_time, size: 16),
                                  const SizedBox(width: 4),
                                  Text(DateFormat('dd.MM.yyyy HH:mm')
                                      .format(draft.date)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              // Ham metin (kırpılmış)
                              Text(
                                draft.rawText.length > 80
                                    ? '${draft.rawText.substring(0, 80)}...'
                                    : draft.rawText,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 12),
                              // Onay / Red butonları
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.close,
                                          size: 18),
                                      label: Text('reject'.tr(ref)),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            theme.colorScheme.error,
                                        side: BorderSide(
                                            color:
                                                theme.colorScheme.error),
                                      ),
                                      onPressed: () => ref
                                          .read(draftProvider.notifier)
                                          .rejectDraft(draft.id),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: FilledButton.icon(
                                      icon: const Icon(Icons.check,
                                          size: 18),
                                      label: Text('approve'.tr(ref)),
                                      onPressed: () async {
                                        // Taslağı gerçek işleme dönüştür
                                        final authState = ref.read(authProvider);
                                        final transaction = TransactionEntity(
                                          title: draft.merchant ??
                                              'auto_added'.tr(ref),
                                          amount: draft.amount,
                                          date: draft.date,
                                          type: TransactionType.expense,
                                          creatorName: authState.userName,
                                          createdBy: authState.userId,
                                        );
                                        await ref
                                            .read(transactionProvider.notifier)
                                            .addTransaction(transaction);
                                        ref
                                            .read(draftProvider.notifier)
                                            .approveDraft(draft.id);
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  '${formatter.format(draft.amount)} eklendi.'),
                                              backgroundColor: Colors.green,
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  /// Paket adını kullanıcı dostu banka adına çevirir.
  String _friendlyPkg(String pkg) {
    const map = {
      'com.garantibbva.retailapp': 'Garanti BBVA',
      'com.isbankasi.mobilebanking': 'Is Bankasi',
      'com.ziraat.ziraatmobil': 'Ziraat',
      'com.akbank.android.apps.akbank': 'Akbank',
      'com.yapikredimobile': 'Yapi Kredi',
      'tr.com.denizbank.mobildeniz': 'Denizbank',
      'com.halkbank.mobilebank': 'Halkbank',
      'com.vkb.mobile': 'VakifBank',
      'com.ingbank.ing': 'ING',
      'com.teb.mobilebanking': 'TEB',
      'com.qnbfinansbank.enpara': 'Enpara',
      'com.odea.odeabank': 'Odeabank',
      'com.papara.app': 'Papara',
    };
    return map[pkg] ?? pkg.split('.').last;
  }
}
