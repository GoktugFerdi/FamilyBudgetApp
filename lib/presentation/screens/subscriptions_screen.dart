import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/core/utils/number_parser.dart';
import 'package:family_budget_app/domain/entities/subscription.dart';
import 'package:family_budget_app/presentation/providers/auth_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/subscription_provider.dart';
import 'package:family_budget_app/presentation/widgets/login_wall_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class SubscriptionsScreen extends ConsumerStatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  ConsumerState<SubscriptionsScreen> createState() =>
      _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends ConsumerState<SubscriptionsScreen> {
  void _showAddSubscriptionDialog() {
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    String cycle = 'monthly';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('add_subscription_title'.tr(ref)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: 'subscription_name_hint'.tr(ref),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: amountController,
                    decoration: InputDecoration(labelText: 'amount'.tr(ref)),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: cycle,
                    decoration: InputDecoration(
                      labelText: 'billing_cycle'.tr(ref),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'weekly',
                        child: Text('weekly'.tr(ref)),
                      ),
                      DropdownMenuItem(
                        value: 'monthly',
                        child: Text('monthly'.tr(ref)),
                      ),
                      DropdownMenuItem(
                        value: 'yearly',
                        child: Text('yearly'.tr(ref)),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          cycle = val;
                        });
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('cancel'.tr(ref)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (titleController.text.isNotEmpty &&
                        amountController.text.isNotEmpty) {
                      final amount = NumberParser.parseAmount(
                        amountController.text,
                      );
                      final sub = Subscription(
                        id: '',
                        userId: ref.read(authProvider).userId ?? '',
                        title: titleController.text,
                        amount: amount,
                        cycle: cycle,
                        createdAt: DateTime.now(),
                      );
                      Navigator.pop(context);
                      await ref
                          .read(subscriptionProvider.notifier)
                          .addSubscription(sub);
                    }
                  },
                  child: Text('add'.tr(ref)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(subscriptionProvider);
    final theme = Theme.of(context);
    final formatter = NumberFormat.currency(locale: 'tr_TR', symbol: '\u20ba');

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () =>
            checkGuestAndProceed(context, ref, _showAddSubscriptionDialog),
        child: const Icon(Icons.add_rounded),
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, st) => Center(child: Text('${'error'.tr(ref)} $err')),
        data: (subs) {
          return RefreshIndicator(
            onRefresh: () async {
              await ref.read(subscriptionProvider.notifier).loadSubscriptions();
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 16, 8),
                    child: Text(
                      'subscriptions_title'.tr(ref),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ),
                if (subs.isEmpty)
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
                                color: AppTheme.debtColor
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(
                                Icons.subscriptions_outlined,
                                size: 30,
                                color: AppTheme.debtColor,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'no_subscriptions'.tr(ref),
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
                          final sub = subs[index];
                          Color color = AppTheme.debtColor;
                          String cycleText = 'monthly'.tr(ref);

                          if (sub.cycle == 'weekly') {
                            cycleText = 'weekly'.tr(ref);
                            color = Colors.purple;
                          } else if (sub.cycle == 'yearly') {
                            cycleText = 'yearly'.tr(ref);
                            color = AppTheme.incomeColor;
                          }

                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 5,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      Icons.subscriptions_rounded,
                                      color: color,
                                      size: 21,
                                    ),
                                  ),
                                  const SizedBox(width: 13),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          sub.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          cycleText,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    formatter.format(sub.amount),
                                    style: AppTheme.tabularStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppTheme.expenseColor
                                          .withValues(alpha: 0.85),
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      ref
                                          .read(subscriptionProvider.notifier)
                                          .deleteSubscription(sub.id);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        childCount: subs.length,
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
