import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/core/utils/app_motion.dart';
import 'package:family_budget_app/domain/entities/streak_data.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/streak_provider.dart';
import 'package:family_budget_app/presentation/widgets/animated_flame.dart';
import 'package:family_budget_app/presentation/widgets/streak_detail_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dashboard üstünde yer alan kompakt Günlük Seri, 7 günlük halka şeridi
/// ve "Bugün Harcama Yapmadım" check-in kartı.
class StreakCard extends ConsumerWidget {
  const StreakCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eval = ref.watch(streakEvaluationProvider);
    final theme = Theme.of(context);
    const emberColor = Color(0xFFF97316);

    final Color statusColor;
    final String statusLabel;
    if (eval.completedToday) {
      statusColor = AppTheme.incomeColor;
      statusLabel = 'streak_completed_today'.tr(ref);
    } else if (eval.atRiskToday) {
      statusColor = emberColor;
      statusLabel = 'streak_keep_alive'.tr(ref);
    } else {
      statusColor = theme.colorScheme.onSurfaceVariant;
      statusLabel = 'streak_start_cta'.tr(ref);
    }

    return TactileScale(
      onTap: () {
        HapticFeedback.selectionClick();
        showStreakDetailSheet(context, ref);
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Üst Satır: Canlı Alev + Seri Sayısı + Durum Rozeti ──────
              Row(
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: AnimatedFlameIcon(
                        size: 34,
                        isActive: eval.currentStreak > 0,
                        isAtRisk: eval.atRiskToday,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          eval.currentStreak > 0
                              ? '${eval.currentStreak} ${'streak_days'.tr(ref)}'
                              : 'streak_start_cta'.tr(ref),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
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
                      color: statusColor.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (eval.completedToday) ...[
                          Icon(
                            Icons.check_circle_rounded,
                            size: 13,
                            color: statusColor,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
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
                const SizedBox(height: 13),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      foregroundColor: AppTheme.incomeColor,
                      backgroundColor:
                          AppTheme.incomeColor.withValues(alpha: 0.08),
                      side: BorderSide(
                        color: AppTheme.incomeColor.withValues(alpha: 0.35),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      HapticFeedback.lightImpact();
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
                    icon: const Icon(Icons.eco_rounded, size: 17),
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
    final hairline = AppTheme.hairlineBorder(context);
    const emberColor = Color(0xFFF97316);

    final Color bg;
    final Color border;
    final Widget? icon;

    switch (day.status) {
      case WeekDayState.completed:
        bg = emberColor;
        border = emberColor;
        icon = const Icon(Icons.check_rounded, size: 15, color: Colors.white);
        break;
      case WeekDayState.noSpend:
        bg = AppTheme.incomeColor;
        border = AppTheme.incomeColor;
        icon = const Icon(Icons.eco_rounded, size: 14, color: Colors.white);
        break;
      case WeekDayState.frozen:
        bg = AppTheme.investmentColor.withValues(alpha: 0.16);
        border = AppTheme.investmentColor;
        icon = const Icon(
          Icons.ac_unit_rounded,
          size: 14,
          color: AppTheme.investmentColor,
        );
        break;
      case WeekDayState.todayPending:
        bg = emberColor.withValues(alpha: 0.1);
        border = emberColor;
        icon = const Icon(
          Icons.local_fire_department_outlined,
          size: 14,
          color: emberColor,
        );
        break;
      case WeekDayState.missed:
        bg = theme.colorScheme.onSurface.withValues(alpha: 0.04);
        border = hairline;
        icon = null;
        break;
      case WeekDayState.future:
        bg = Colors.transparent;
        border = hairline;
        icon = null;
        break;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 31,
          height: 31,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: border, width: 1.5),
          ),
          child: icon,
        ),
        const SizedBox(height: 5),
        Text(
          'weekday_${day.weekday}'.tr(ref),
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 10.5,
            fontWeight: day.status == WeekDayState.todayPending
                ? FontWeight.w700
                : FontWeight.w500,
            color: day.status == WeekDayState.todayPending
                ? emberColor
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// AppBar'da gösterilen canlı alevli kompakt seri rozeti.
class StreakAppBarBadge extends ConsumerWidget {
  const StreakAppBarBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eval = ref.watch(streakEvaluationProvider);
    final active = eval.completedToday;
    const emberColor = Color(0xFFEA580C);
    final accent = active ? emberColor : AppTheme.debtColor;

    return TactileScale(
      onTap: () {
        HapticFeedback.selectionClick();
        showStreakDetailSheet(context, ref);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent.withValues(alpha: 0.30)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedFlameIcon(
              size: 18,
              isActive: eval.currentStreak > 0,
              isAtRisk: eval.atRiskToday,
            ),
            const SizedBox(width: 4),
            Text(
              '${eval.currentStreak}',
              style: AppTheme.tabularStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
