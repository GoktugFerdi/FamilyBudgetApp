import 'package:family_budget_app/core/constants/philosopher_quotes.dart';
import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/domain/entities/streak_data.dart';
import 'package:family_budget_app/presentation/providers/current_day_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/streak_provider.dart';
import 'package:family_budget_app/presentation/widgets/animated_flame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showStreakDetailSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const _StreakDetailSheet(),
  );
}

class _StreakDetailSheet extends ConsumerStatefulWidget {
  const _StreakDetailSheet();

  @override
  ConsumerState<_StreakDetailSheet> createState() => _StreakDetailSheetState();
}

class _StreakDetailSheetState extends ConsumerState<_StreakDetailSheet> {
  int _quoteOffset = 0;

  IconData _badgeIcon(String key) {
    return switch (key) {
      'spark' => Icons.auto_awesome_rounded,
      'flame' => Icons.local_fire_department_rounded,
      'bolt' => Icons.bolt_rounded,
      'crown' => Icons.workspace_premium_rounded,
      'legend' => Icons.emoji_events_rounded,
      _ => Icons.star_rounded,
    };
  }

  Future<void> _pickReminderTime(StreakData data) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: data.reminderHour,
        minute: data.reminderMinute,
      ),
    );
    if (picked != null && mounted) {
      await ref
          .read(streakProvider.notifier)
          .setReminderTime(picked.hour, picked.minute);
    }
  }

  Future<void> _previewNotification() async {
    final payload = await ref.read(streakProvider.notifier).sendTestReminder();
    if (!mounted) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.notifications_active_rounded,
                color: Colors.deepOrange,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'notification_preview_title'.tr(ref),
                  style: const TextStyle(fontSize: 17),
                ),
              ),
            ],
          ),
          content: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_rounded,
                      size: 15,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'app_title'.tr(ref),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'now'.tr(ref),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  payload.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  payload.body,
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('ok'.tr(ref)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(streakProvider);
    final eval = ref.watch(streakEvaluationProvider);
    final today = ref.watch(currentDayProvider);
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);

    final baseQuoteDate = DateTime(today.year, today.month, today.day + _quoteOffset);
    final quote = PhilosopherQuotes.forDate(baseQuoteDate, lang: lang);

    final timeFormatted =
        '${data.reminderHour.toString().padLeft(2, '0')}:${data.reminderMinute.toString().padLeft(2, '0')}';

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        builder: (context, scrollController) {
          return ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
              const SizedBox(height: 16),

              // Başlık
              Row(
                children: [
                  AnimatedFlameIcon(
                    size: 32,
                    isActive: eval.currentStreak > 0,
                    isAtRisk: eval.atRiskToday,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'streak_title'.tr(ref),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── 3'lü Metrik Şeridi ──────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      icon: Icons.local_fire_department_rounded,
                      color: Colors.deepOrange,
                      value: '${eval.currentStreak}',
                      label: 'streak_current'.tr(ref),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatTile(
                      icon: Icons.emoji_events_rounded,
                      color: Colors.amber.shade700,
                      value: '${eval.longestStreak}',
                      label: 'streak_longest'.tr(ref),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatTile(
                      icon: Icons.ac_unit_rounded,
                      color: Colors.lightBlue,
                      value:
                          '${eval.freezesRemaining}/${StreakData.maxMonthlyFreezes}',
                      label: 'streak_freezes'.tr(ref),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'streak_freeze_desc'.tr(ref),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),

              // ── Günün Filozof Sözü Kartı ────────────────────────────────
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.format_quote_rounded,
                          color: Colors.amber.shade700,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'quote_of_the_day'.tr(ref),
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: () {
                            setState(() => _quoteOffset++);
                          },
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: Text(
                            'next_quote'.tr(ref),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '"${quote.text}"',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '— ${quote.author}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Başarı Rozetleri ────────────────────────────────────────
              Text(
                'streak_badges'.tr(ref),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: eval.milestones.map((m) {
                  final unlocked = m.unlocked;
                  return Container(
                    width: 104,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: unlocked
                          ? Colors.deepOrange.withValues(alpha: 0.14)
                          : theme.colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: unlocked
                            ? Colors.deepOrange.withValues(alpha: 0.6)
                            : theme.colorScheme.outlineVariant
                                .withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _badgeIcon(m.iconKey),
                          size: 24,
                          color: unlocked
                              ? Colors.deepOrange
                              : theme.colorScheme.outline,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${m.targetDays} ${'days_short'.tr(ref)}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: unlocked
                                ? theme.colorScheme.onSurface
                                : theme.colorScheme.outline,
                          ),
                        ),
                        Text(
                          m.titleKey.tr(ref),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10.5,
                            color: unlocked
                                ? theme.colorScheme.onSurfaceVariant
                                : theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 8),

              // ── Günlük Motivasyon Bildirimi Ayarları ────────────────────
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(
                  Icons.notifications_active_outlined,
                  color: AppTheme.incomeColor,
                ),
                title: Text(
                  'daily_reminder'.tr(ref),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'daily_reminder_desc'.tr(ref),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                value: data.reminderEnabled,
                onChanged: (val) {
                  ref.read(streakProvider.notifier).setReminderEnabled(val);
                },
              ),
              if (data.reminderEnabled) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule_rounded),
                  title: Text('reminder_time'.tr(ref)),
                  trailing: FilledButton.tonal(
                    onPressed: () => _pickReminderTime(data),
                    child: Text(
                      timeFormatted,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _previewNotification,
                    icon: const Icon(Icons.mark_chat_unread_outlined, size: 18),
                    label: Text('preview_notification'.tr(ref)),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _StatTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
