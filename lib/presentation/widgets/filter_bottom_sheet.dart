import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Zaman + Kategori filtresi için Bottom Sheet.
/// Herhangi bir ekrandan `showFilterBottomSheet(context, ref)` ile çağrılır.
Future<void> showFilterBottomSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const _FilterBottomSheet(),
  );
}

class _FilterBottomSheet extends ConsumerWidget {
  const _FilterBottomSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTime = ref.watch(timeFilterProvider);
    final currentCategory = ref.watch(categoryFilterProvider);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tutamaç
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
          const SizedBox(height: 20),

          // Başlık
          Row(
            children: [
              const Icon(Icons.filter_list_rounded, size: 22),
              const SizedBox(width: 8),
              Text(
                'filter'.tr(ref),
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              // Filtreleri Sıfırla
              TextButton.icon(
                onPressed: () {
                  ref.read(timeFilterProvider.notifier).state =
                      TimeFilter.monthly;
                  ref.read(categoryFilterProvider.notifier).state = null;
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.refresh, size: 18),
                label: Text('reset_filter'.tr(ref)),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Zaman Filtresi ──────────────────────────────────────────────
          Text(
            'time_period'.tr(ref),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: TimeFilter.values.map((filter) {
              final isSelected = currentTime == filter;
              return ChoiceChip(
                label: Text(_timeFilterLabel(filter, ref)),
                selected: isSelected,
                onSelected: (_) {
                  ref.read(timeFilterProvider.notifier).state = filter;
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // ── Kategori Filtresi ───────────────────────────────────────────
          Text(
            'category'.tr(ref),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              // "Tümü" chip'i
              ChoiceChip(
                label: Text('all'.tr(ref)),
                selected: currentCategory == null,
                onSelected: (_) {
                  ref.read(categoryFilterProvider.notifier).state = null;
                },
              ),
              ...TransactionType.values.map((type) {
                final isSelected = currentCategory == type;
                return ChoiceChip(
                  avatar: Icon(
                    _typeIcon(type),
                    size: 16,
                    color: isSelected
                        ? theme.colorScheme.onSecondaryContainer
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  label: Text(_typeLabel(type, ref)),
                  selected: isSelected,
                  onSelected: (_) {
                    ref.read(categoryFilterProvider.notifier).state =
                        isSelected ? null : type;
                  },
                );
              }),
            ],
          ),
          const SizedBox(height: 28),

          // Uygula Butonu
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text('apply_filter'.tr(ref)),
            ),
          ),
        ],
      ),
    );
  }

  String _timeFilterLabel(TimeFilter f, WidgetRef ref) {
    switch (f) {
      case TimeFilter.daily:
        return 'daily'.tr(ref);
      case TimeFilter.weekly:
        return 'weekly'.tr(ref);
      case TimeFilter.monthly:
        return 'monthly'.tr(ref);
      case TimeFilter.yearly:
        return 'yearly'.tr(ref);
    }
  }

  String _typeLabel(TransactionType t, WidgetRef ref) {
    switch (t) {
      case TransactionType.income:
        return 'income'.tr(ref);
      case TransactionType.expense:
        return 'expense'.tr(ref);
      case TransactionType.debt:
        return 'debt'.tr(ref);
      case TransactionType.investment:
        return 'investment'.tr(ref);
    }
  }

  IconData _typeIcon(TransactionType t) {
    switch (t) {
      case TransactionType.income:
        return Icons.arrow_upward;
      case TransactionType.expense:
        return Icons.arrow_downward;
      case TransactionType.debt:
        return Icons.money_off;
      case TransactionType.investment:
        return Icons.trending_up;
    }
  }
}

/// Aktif filtre özetini badge olarak gösteren küçük widget.
/// AppBar actions'da kullanılır.
class FilterBadge extends ConsumerWidget {
  final VoidCallback onTap;
  const FilterBadge({super.key, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timeFilter = ref.watch(timeFilterProvider);
    final categoryFilter = ref.watch(categoryFilterProvider);
    final hasActiveFilter =
        timeFilter != TimeFilter.monthly || categoryFilter != null;

    return Stack(
      children: [
        IconButton(
          icon: const Icon(Icons.filter_list_rounded),
          tooltip: 'filter'.tr(ref),
          onPressed: onTap,
        ),
        if (hasActiveFilter)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}
