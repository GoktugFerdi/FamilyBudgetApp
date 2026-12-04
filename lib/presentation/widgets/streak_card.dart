import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/domain/entities/streak_data.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/streak_provider.dart';
import 'package:family_budget_app/presentation/widgets/streak_detail_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dashboard üstünde yer alan kompakt Günlük Seri, 7 günlük halka şeridi
/// ve "Bugün Harcama Yapmadım" check-in kartı.
class StreakCard extends ConsumerWidget {
  const StreakCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eval = ref.watch(streakEvaluationProvider);
    final theme = Theme.of(context);

    final Color statusColor;
    final String statusLabel;
    if (eval.completedToday) {
      statusColor = AppTheme.incomeColor;
      statusLabel = 'streak_completed_today'.tr(ref);
    } else if (eval.atRiskToday) {
      statusColor = Colors.deepOrange;
      statusLabel = 'streak_keep_alive'.tr(ref);
    } else {
      statusColor = theme.colorScheme.onSurfaceVariant;
      statusLabel = 'streak_start_cta'.tr(ref);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showStreakDetailSheet(context, ref),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Üst Satır: Alev + Seri Sayısı + Durum Rozeti ────────────
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (eval.currentStreak > 0
                              ? Colors.deepOrange
                              : theme.colorScheme.outline)
                          .withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      color: eval.currentStreak > 0
                          ? Colors.deepOrange
                          : theme.colorScheme.outline,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          eval.currentStreak > 0
                              ? '${eval.currentStreak} ${'streak_days'.tr(ref)}'
                              : 'streak_start_cta'.tr(ref),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (eval.longestStreak > 0)
                          Text(
                            '${'streak_longest'.tr(ref)}: ${eval.longestStreak} ${'days_short'.tr(ref)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (eval.completedToday) ...[
                          Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: statusColor,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Haftalık 7 Gün Halkaları (Pzt .. Paz) ──────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: eval.currentWeekDays.map((day) {
                  return _WeekDayPill(day: day);
                }).toList(),
              ),

              // ── Bugün Tamamlanmadıysa: "Bugün Harcama Yapmadım" ────────
              if (!eval.completedToday) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: AppTheme.incomeColor,
                      side: BorderSide(
                        color: AppTheme.incomeColor.withValues(alpha: 0.55),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      await ref
                          .read(streakProvider.notifier)
                          .checkInNoSpendToday();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('streak_no_spend_done'.tr(ref)),
                            backgroundColor: AppTheme.incomeColor,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.eco_outlined, size: 17),
                    label: Text('streak_no_spend_btn'.tr(ref)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekDayPill extends ConsumerWidget {
  final WeekDayStatus day;

  const _WeekDayPill({required this.day});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final Color bg;
    final Color border;
    final Widget? icon;

    switch (day.status) {
      case WeekDayState.completed:
        bg = Colors.deepOrange;
        border = Colors.deepOrange;
        icon = const Icon(Icons.check_rounded, size: 15, color: Colors.white);
        break;
      case WeekDayState.noSpend:
        bg = AppTheme.incomeColor;
        border = AppTheme.incomeColor;
        icon = const Icon(Icons.eco_rounded, size: 14, color: Colors.white);
        break;
      case WeekDayState.frozen:
        bg = Colors.lightBlue.withValues(alpha: 0.2);
        border = Colors.lightBlue;
        icon = const Icon(Icons.ac_unit_rounded,
            size: 14, color: Colors.lightBlue);
        break;
      case WeekDayState.todayPending:
        bg = Colors.deepOrange.withValues(alpha: 0.1);
        border = Colors.deepOrange;
        icon = const Icon(Icons.local_fire_department_outlined,
            size: 14, color: Colors.deepOrange);
        break;
      case WeekDayState.missed:
        bg = theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35);
        border = theme.colorScheme.outlineVariant.withValues(alpha: 0.5);
        icon = null;
        break;
      case WeekDayState.future:
        bg = Colors.transparent;
        border = theme.colorScheme.outlineVariant.withValues(alpha: 0.35);
        icon = null;
        break;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: border, width: 1.5),
          ),
          child: icon,
        ),
        const SizedBox(height: 4),
        Text(
          'weekday_${day.weekday}'.tr(ref),
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 10.5,
            fontWeight: day.status == WeekDayState.todayPending
                ? FontWeight.bold
                : FontWeight.w500,
            color: day.status == WeekDayState.todayPending
                ? Colors.deepOrange
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// İşlemler ekranı AppBar'ında gösterilen kompakt alev seri rozeti.
class StreakAppBarBadge extends ConsumerWidget {
  const StreakAppBarBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eval = ref.watch(streakEvaluationProvider);
    final active = eval.completedToday;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => showStreakDetailSheet(context, ref),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: (active ? Colors.deepOrange : Colors.amber.shade700)
                .withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: (active ? Colors.deepOrange : Colors.amber.shade700)
                  .withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                size: 16,
                color: active ? Colors.deepOrange : Colors.amber.shade700,
              ),
              const SizedBox(width: 3),
              Text(
                '${eval.currentStreak}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: active ? Colors.deepOrange : Colors.amber.shade700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
