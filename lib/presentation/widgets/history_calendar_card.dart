import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/domain/entities/transaction.dart';
import 'package:family_budget_app/presentation/providers/current_day_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Yerelleştirilmiş ay adını döner (1 = Ocak/January ... 12 = Aralık/December).
String localizedMonthName(WidgetRef ref, int month) => 'month_$month'.tr(ref);

/// Okunabilir gün başlığı döner (örn. "4 Aralık 2026").
String formatLocalizedDay(WidgetRef ref, DateTime date) =>
    '${date.day} ${localizedMonthName(ref, date.month)} ${date.year}';

/// Aktivite noktalı, 7 temaya uyumlu, hafif aylık takvim kartı.
class HistoryCalendarCard extends ConsumerWidget {
  final DateTime focusedMonth;
  final DateTime selectedDate;
  final DateTime today;
  final bool highlightSelectedDay;
  final Map<int, Set<TransactionType>> activeDays;
  final ValueChanged<DateTime> onDaySelected;
  final ValueChanged<int> onMonthChanged;
  final VoidCallback onJumpToDate;
  final VoidCallback onGoToToday;

  const HistoryCalendarCard({
    super.key,
    required this.focusedMonth,
    required this.selectedDate,
    required this.today,
    required this.highlightSelectedDay,
    required this.activeDays,
    required this.onDaySelected,
    required this.onMonthChanged,
    required this.onJumpToDate,
    required this.onGoToToday,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // 7 temanın tamamında (Gece Mavisi, Bordo, Mermer Beyazı dahil)
    // yüksek kontrast sağlayan seçim rengi.
    final Color selectedBg = isDark
        ? theme.colorScheme.secondaryContainer
        : theme.colorScheme.primary;
    final Color selectedFg =
        ThemeData.estimateBrightnessForColor(selectedBg) == Brightness.dark
        ? Colors.white
        : Colors.black87;
    final Color todayBorder = isDark
        ? theme.colorScheme.secondary
        : theme.colorScheme.primary;

    final firstOfMonth = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final daysInMonth = DateTime(
      focusedMonth.year,
      focusedMonth.month + 1,
      0,
    ).day;
    // Pazartesi = 0 ... Pazar = 6
    final leadingEmptyCells = firstOfMonth.weekday - 1;
    final totalCells = leadingEmptyCells + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    final isViewingCurrentMonthAndToday =
        focusedMonth.year == today.year &&
        focusedMonth.month == today.month &&
        isSameCalendarDay(selectedDate, today);

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Ay Başlığı & Navigasyon ────────────────────────────────────
            Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onMonthChanged(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: onJumpToDate,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${localizedMonthName(ref, focusedMonth.month)} ${focusedMonth.year}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_drop_down_rounded,
                            size: 20,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!isViewingCurrentMonthAndToday)
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                    ),
                    onPressed: onGoToToday,
                    child: Text(
                      'today'.tr(ref),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: todayBorder,
                      ),
                    ),
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onMonthChanged(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // ── Hafta Günleri (Pzt .. Paz) ────────────────────────────────
            Row(
              children: List.generate(7, (index) {
                final weekdayNum = index + 1;
                return Expanded(
                  child: Center(
                    child: Text(
                      'weekday_$weekdayNum'.tr(ref),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 6),

            // ── Gün Izgarası (Ay Değişiminde Yumuşak Geçiş) ────────────────
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutQuart,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.03, 0),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: Column(
                key: ValueKey<String>(
                  '${focusedMonth.year}-${focusedMonth.month}',
                ),
                children: List.generate(rowCount, (row) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    child: Row(
                      children: List.generate(7, (col) {
                        final cellIndex = row * 7 + col;
                        final dayNumber = cellIndex - leadingEmptyCells + 1;
                        if (dayNumber < 1 || dayNumber > daysInMonth) {
                          return const Expanded(child: SizedBox(height: 34));
                        }

                        final cellDate = DateTime(
                          focusedMonth.year,
                          focusedMonth.month,
                          dayNumber,
                        );
                        final isSelected =
                            highlightSelectedDay &&
                            isSameCalendarDay(cellDate, selectedDate);
                        final isToday = isSameCalendarDay(cellDate, today);
                        final typesOnDay = activeDays[dayNumber];

                        return Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => onDaySelected(cellDate),
                            child: SizedBox(
                              height: 34,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 190),
                                    curve: Curves.easeOutCubic,
                                    width: 25,
                                    height: 25,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? selectedBg
                                          : Colors.transparent,
                                      shape: BoxShape.circle,
                                      border: !isSelected && isToday
                                          ? Border.all(
                                              color: todayBorder,
                                              width: 1.5,
                                            )
                                          : null,
                                    ),
                                    child: Text(
                                      '$dayNumber',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: isSelected || isToday
                                            ? FontWeight.bold
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? selectedFg
                                            : theme.colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  SizedBox(
                                    height: 4.5,
                                    child:
                                        typesOnDay == null || typesOnDay.isEmpty
                                        ? null
                                        : _ActivityDots(types: typesOnDay),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityDots extends StatelessWidget {
  final Set<TransactionType> types;

  const _ActivityDots({required this.types});

  static const List<TransactionType> _displayOrder = [
    TransactionType.expense,
    TransactionType.income,
    TransactionType.debt,
    TransactionType.investment,
  ];

  Color _dotColor(TransactionType type) {
    return switch (type) {
      TransactionType.income => AppTheme.incomeColor,
      TransactionType.expense => AppTheme.expenseColor,
      TransactionType.debt => AppTheme.debtColor,
      TransactionType.investment => AppTheme.investmentColor,
    };
  }

  @override
  Widget build(BuildContext context) {
    final ordered = _displayOrder
        .where(types.contains)
        .take(3)
        .toList(growable: false);

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: ordered.map((type) {
        return Container(
          width: 4.5,
          height: 4.5,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: _dotColor(type),
            shape: BoxShape.circle,
          ),
        );
      }).toList(),
    );
  }
}
