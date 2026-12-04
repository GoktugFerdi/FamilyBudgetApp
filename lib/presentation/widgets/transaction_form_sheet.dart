import 'package:family_budget_app/core/utils/number_parser.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/auth_provider.dart';
import 'package:family_budget_app/presentation/providers/current_day_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Yeni işlem ekleme veya mevcut işlemi düzenleme Bottom Sheet'i.
/// Kayıt başarılı olduğunda [onSaved] callback'ine kaydedilen tarih iletilir.
Future<void> showTransactionFormSheet(
  BuildContext context,
  WidgetRef ref, {
  TransactionEntity? existingTransaction,
  DateTime? initialDate,
  void Function(DateTime savedDate)? onSaved,
}) {
  final titleController = TextEditingController(
    text: existingTransaction?.title ?? '',
  );

  String amountText = '';
  if (existingTransaction != null) {
    if (existingTransaction.amount % 1000 == 0 &&
        existingTransaction.amount >= 1000) {
      amountText = (existingTransaction.amount / 1000).toStringAsFixed(1);
    } else {
      amountText = existingTransaction.amount.toString().replaceAll('.', ',');
    }
  }
  final amountController = TextEditingController(text: amountText);

  TransactionType selectedType =
      existingTransaction?.type ?? TransactionType.expense;
  DateTime selectedDate =
      existingTransaction?.date ?? initialDate ?? DateTime.now();

  final auth = ref.read(authProvider);
  final activePlan = auth.activePlan;
  final currentUser = auth.userName;
  final currentUserId = auth.userId;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (modalContext, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(modalContext).viewInsets.bottom,
              left: 16,
              right: 16,
              top: 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Theme.of(modalContext).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Text(
                    existingTransaction != null
                        ? 'edit_transaction'.tr(ref)
                        : 'new_transaction'.tr(ref),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: 'transaction_title'.tr(ref),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: amountController,
                    decoration: InputDecoration(
                      labelText: 'amount'.tr(ref),
                    ),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('date_select'.tr(ref)),
                    subtitle: Text(
                      DateFormat('dd.MM.yyyy').format(selectedDate),
                    ),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: modalContext,
                        initialDate: selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        final now = DateTime.now();
                        final updatedDate = isSameCalendarDay(picked, now)
                            ? DateTime(
                                picked.year,
                                picked.month,
                                picked.day,
                                now.hour,
                                now.minute,
                              )
                            : DateTime(
                                picked.year,
                                picked.month,
                                picked.day,
                                selectedDate.hour,
                                selectedDate.minute,
                              );
                        setModalState(() => selectedDate = updatedDate);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<TransactionType>(
                    segments: [
                      ButtonSegment(
                        value: TransactionType.income,
                        label: Text('income'.tr(ref)),
                      ),
                      ButtonSegment(
                        value: TransactionType.expense,
                        label: Text('expense'.tr(ref)),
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
                    selected: {selectedType},
                    onSelectionChanged: (Set<TransactionType> newSel) {
                      setModalState(() => selectedType = newSel.first);
                    },
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        final title = titleController.text.trim();
                        final rawAmount = amountController.text.trim();
                        if (title.isEmpty || rawAmount.isEmpty) return;

                        final amount = NumberParser.parseAmount(rawAmount);
                        final transaction = TransactionEntity(
                          id: existingTransaction?.id,
                          title: title,
                          amount: amount,
                          date: selectedDate,
                          type: selectedType,
                          description: existingTransaction?.description,
                          creatorName: existingTransaction?.creatorName ??
                              (activePlan == 'family' ? currentUser : null),
                          createdBy:
                              existingTransaction?.createdBy ?? currentUserId,
                        );

                        Navigator.pop(sheetContext);

                        if (existingTransaction != null) {
                          final ok = await ref
                              .read(transactionProvider.notifier)
                              .updateTransaction(transaction);
                          if (!ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('no_permission'.tr(ref)),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }
                          onSaved?.call(selectedDate);
                        } else {
                          await ref
                              .read(transactionProvider.notifier)
                              .addTransaction(transaction);
                          onSaved?.call(selectedDate);
                        }
                      },
                      child: Text('save'.tr(ref)),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
