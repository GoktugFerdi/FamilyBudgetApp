import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/domain/entities/goal.dart';
import 'package:family_budget_app/presentation/providers/goal_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/widgets/login_wall_bottom_sheet.dart';
import 'package:family_budget_app/core/utils/number_parser.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  final formatter = NumberFormat.currency(locale: 'tr_TR', symbol: '₺');

  void _showAddDialog() {
    final titleController = TextEditingController();
    final targetAmountController = TextEditingController();
    final currentAmountController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'new_goal'.tr(ref),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                decoration: InputDecoration(labelText: 'goal_title'.tr(ref)),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: targetAmountController,
                decoration: InputDecoration(labelText: 'target_amount'.tr(ref)),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: currentAmountController,
                decoration: InputDecoration(
                  labelText: 'current_amount'.tr(ref),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (titleController.text.isNotEmpty &&
                        targetAmountController.text.isNotEmpty) {
                      final targetAmount = NumberParser.parseAmount(targetAmountController.text);
                      final currentAmount = NumberParser.parseAmount(currentAmountController.text);
                      final goal = GoalEntity(
                        title: titleController.text,
                        targetAmount: targetAmount,
                        currentAmount: currentAmount,
                        deadline: DateTime.now().add(
                          const Duration(days: 365),
                        ),
                      );
                      Navigator.pop(context);
                      await ref.read(goalProvider.notifier).addGoal(goal);
                    }
                  },
                  child: Text('save'.tr(ref)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  void _showAddProgressDialog(GoalEntity goal) {
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('${'add_money_for'.tr(ref)}: ${goal.title}'),
          content: TextField(
            controller: amountController,
            decoration: InputDecoration(hintText: 'enter_amount_hint'.tr(ref)),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('cancel'.tr(ref)),
            ),
            ElevatedButton(
              onPressed: () async {
                final amountToAdd = NumberParser.parseAmount(amountController.text);
                final remaining = goal.targetAmount - goal.currentAmount;
                if (amountToAdd > 0) {
                  Navigator.pop(context);
                  await ref
                      .read(goalProvider.notifier)
                      .updateGoalProgress(
                        goal.id!,
                        goal.currentAmount + amountToAdd,
                      );
                  if (amountToAdd >= remaining && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('congratulations'.tr(ref))),
                    );
                  }
                }
              },
              child: Text('add'.tr(ref)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final goalState = ref.watch(goalProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: goalState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('${'error'.tr(ref)} $err')),
        data: (goals) {
          return RefreshIndicator(
            onRefresh: () async {
              await ref.read(goalProvider.notifier).loadGoals();
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 16, 8),
                    child: Text(
                      'goals'.tr(ref),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ),
                if (goals.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: AppTheme.incomeColor
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(
                                Icons.flag_outlined,
                                size: 30,
                                color: AppTheme.incomeColor,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'no_goals'.tr(ref),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.only(bottom: 88),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final goal = goals[index];
                          final pct =
                              (goal.progressPercentage.clamp(0.0, 1.0) * 100);
                          return Dismissible(
                            key: Key('goal_${goal.id ?? index}'),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.expenseColor,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 22),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.white,
                              ),
                            ),
                            onDismissed: (_) {
                              ref.read(goalProvider.notifier).deleteGoal(goal.id!);
                            },
                            child: Card(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: AppTheme.incomeColor
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: const Icon(
                                            Icons.flag_rounded,
                                            color: AppTheme.incomeColor,
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            goal.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        FilledButton.tonalIcon(
                                          style: FilledButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                          ),
                                          onPressed: () => checkGuestAndProceed(
                                            context,
                                            ref,
                                            () => _showAddProgressDialog(goal),
                                          ),
                                          icon: const Icon(
                                            Icons.add_rounded,
                                            size: 16,
                                          ),
                                          label: Text(
                                            'add'.tr(ref),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    TweenAnimationBuilder<double>(
                                      tween: Tween<double>(
                                        end: goal.progressPercentage
                                            .clamp(0.0, 1.0),
                                      ),
                                      duration:
                                          const Duration(milliseconds: 420),
                                      curve: Curves.easeOutCubic,
                                      builder: (context, val, _) {
                                        return ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: LinearProgressIndicator(
                                            value: val,
                                            backgroundColor: theme
                                                .colorScheme.onSurface
                                                .withValues(alpha: 0.08),
                                            color: AppTheme.incomeColor,
                                            minHeight: 9,
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${formatter.format(goal.currentAmount)} / ${formatter.format(goal.targetAmount)}',
                                          style: AppTheme.tabularStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.incomeColor
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            '%${pct.toStringAsFixed(0)}',
                                            style: AppTheme.tabularStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.incomeColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${'remaining_label'.tr(ref)}: ${formatter.format(goal.remainingAmount)}',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                        childCount: goals.length,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => checkGuestAndProceed(context, ref, _showAddDialog),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}
