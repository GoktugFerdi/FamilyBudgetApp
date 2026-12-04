import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/core/utils/app_motion.dart';
import 'package:family_budget_app/core/utils/pdf_generator.dart';
import 'package:family_budget_app/presentation/providers/alert_provider.dart';
import 'package:family_budget_app/presentation/providers/auth_provider.dart';
import 'package:family_budget_app/presentation/providers/bank_debt_provider.dart';
import 'package:family_budget_app/presentation/providers/budget_limit_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/providers/subscription_provider.dart';
import 'package:family_budget_app/presentation/providers/transaction_provider.dart';
import 'package:family_budget_app/presentation/widgets/streak_card.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final PageController _pageController = PageController();
  int _currentChartIndex = 0;
  int _touchedPieIndex = -1;
  int _touchedBarIndex = -1;

  static final NumberFormat _formatter =
      NumberFormat.currency(locale: 'tr_TR', symbol: '\u20ba');

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _switchChart(int index) {
    if (_currentChartIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _currentChartIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  String _filterLabel(TimeFilter filter) {
    return switch (filter) {
      TimeFilter.daily => 'daily'.tr(ref),
      TimeFilter.weekly => 'weekly'.tr(ref),
      TimeFilter.monthly => 'monthly'.tr(ref),
      TimeFilter.yearly => 'yearly'.tr(ref),
    };
  }

  @override
  Widget build(BuildContext context) {
    final filteredState = ref.watch(dashboardTransactionsProvider);
    final bankDebtsState = ref.watch(bankDebtProvider);
    final subscriptionsState = ref.watch(subscriptionProvider);
    final currentFilter = ref.watch(timeFilterProvider);
    final dismissedAlerts = ref.watch(alertProvider);
    final budgetLimits = ref.watch(budgetLimitProvider);
    final theme = Theme.of(context);

    return filteredState.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('${'error'.tr(ref)} $err')),
      data: (transactions) {
        final bankDebtsList = bankDebtsState.value ?? [];

        final income = getTotalIncome(transactions);
        final expense = getTotalExpense(transactions);
        final bankDebtAmount = getBankDebtForFilter(
          bankDebtsList,
          currentFilter,
        );
        final debt = getTotalDebt(transactions) + bankDebtAmount;
        final investment = getTotalInvestment(transactions);

        double weeklySub = 0;
        double monthlySub = 0;
        double yearlySub = 0;
        final subsList = subscriptionsState.value ?? [];
        for (final sub in subsList) {
          if (sub.cycle == 'weekly') {
            weeklySub += sub.amount;
          } else if (sub.cycle == 'monthly') {
            monthlySub += sub.amount;
          } else if (sub.cycle == 'yearly') {
            yearlySub += sub.amount;
          }
        }

        final netBalance = income - expense - debt - investment;

        final upcomingDebts = bankDebtsList.where((d) {
          if (d.dueDate == null) return false;
          if (dismissedAlerts.contains(d.id)) return false;
          final difference = d.dueDate!.difference(DateTime.now()).inDays;
          return difference >= 0 && difference <= 3;
        }).toList();

        double? currentLimit;
        switch (currentFilter) {
          case TimeFilter.daily:
            currentLimit = budgetLimits.dailyLimit;
            break;
          case TimeFilter.weekly:
            currentLimit = budgetLimits.weeklyLimit;
            break;
          case TimeFilter.monthly:
            currentLimit = budgetLimits.monthlyLimit;
            break;
          case TimeFilter.yearly:
            currentLimit = budgetLimits.yearlyLimit;
            break;
        }

        final bool isLimitExceeded = currentLimit != null &&
            currentLimit > 0 &&
            expense >= currentLimit;
        final bool isLimitApproaching = !isLimitExceeded &&
            currentLimit != null &&
            currentLimit > 0 &&
            expense >= currentLimit * 0.8;

        final hasAnyChartData = income > 0 ||
            expense > 0 ||
            debt > 0 ||
            investment > 0 ||
            weeklySub > 0 ||
            monthlySub > 0 ||
            yearlySub > 0;

        return RefreshIndicator(
          onRefresh: () async {
            await ref.read(transactionProvider.notifier).loadTransactions();
            await ref.read(bankDebtProvider.notifier).loadDebts();
            await ref.read(subscriptionProvider.notifier).loadSubscriptions();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            children: [
              // ── Zaman Filtresi + PDF Rapor Kısayolu ─────────────────────
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<TimeFilter>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: TimeFilter.daily,
                          label: Text(
                            'daily'.tr(ref),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        ButtonSegment(
                          value: TimeFilter.weekly,
                          label: Text(
                            'weekly'.tr(ref),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        ButtonSegment(
                          value: TimeFilter.monthly,
                          label: Text(
                            'monthly'.tr(ref),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        ButtonSegment(
                          value: TimeFilter.yearly,
                          label: Text(
                            'yearly'.tr(ref),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                      selected: {currentFilter},
                      onSelectionChanged: (Set<TimeFilter> newSelection) {
                        HapticFeedback.selectionClick();
                        ref.read(timeFilterProvider.notifier).state =
                            newSelection.first;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'pdf_report_title'.tr(ref),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        final activePlan = ref.read(authProvider).activePlan;
                        PdfGenerator.generateAndPrintPdf(
                          transactions: transactions,
                          title: 'pdf_report_title'.tr(ref),
                          incomeLabel: 'pdf_income'.tr(ref),
                          expenseLabel: 'pdf_expense'.tr(ref),
                          netLabel: 'pdf_net'.tr(ref),
                          personLabel: 'person'.tr(ref),
                          isFamilyPlan: activePlan == 'family',
                        );
                      },
                      child: Container(
                        width: 42,
                        height: 40,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.hairlineBorder(context),
                          ),
                        ),
                        child: const Icon(
                          Icons.picture_as_pdf_rounded,
                          color: AppTheme.expenseColor,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Yaklaşan Ödeme Uyarıları ────────────────────────────────
              if (upcomingDebts.isNotEmpty)
                ...upcomingDebts.map(
                  (d) => Dismissible(
                    key: Key('alert_${d.id}'),
                    direction: DismissDirection.horizontal,
                    onDismissed: (_) {
                      ref.read(alertProvider.notifier).dismissAlert(d.id!);
                    },
                    child: _AlertBanner(
                      color: AppTheme.debtColor,
                      icon: Icons.warning_amber_rounded,
                      title: '${d.creditorName} ${'upcoming_payment'.tr(ref)}',
                      subtitle:
                          '${_formatter.format(d.monthlyInstallmentAmount)} · ${DateFormat('dd.MM.yyyy').format(d.dueDate!)} · ${'swipe_to_close'.tr(ref)}',
                    ),
                  ),
                ),

              // ── Harcama Limiti Uyarıları ────────────────────────────────
              if (isLimitExceeded)
                _AlertBanner(
                  color: AppTheme.expenseColor,
                  icon: Icons.error_outline_rounded,
                  title: 'exceeded_limit'.tr(ref),
                  subtitle:
                      '${_formatter.format(expense)} / ${_formatter.format(currentLimit)} · ${'exceeded_desc'.tr(ref)}',
                )
              else if (isLimitApproaching)
                _AlertBanner(
                  color: AppTheme.debtColor,
                  icon: Icons.warning_amber_rounded,
                  title: 'approaching_limit'.tr(ref),
                  subtitle:
                      '${_formatter.format(expense)} / ${_formatter.format(currentLimit)} · ${'approaching_desc'.tr(ref)}',
                ),

              // ── Editoryal Açık Bakiye Başlığı (Kutu İçinde Kutu Yok) ────
              StaggeredEntrance(
                index: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 6, 4, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'net_balance'.tr(ref).toUpperCase(),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.onSurfaceVariant
                                      .withValues(alpha: 0.5),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _filterLabel(currentFilter),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(end: netBalance),
                            duration: const Duration(milliseconds: 480),
                            curve: Curves.easeOutQuart,
                            builder: (context, animatedValue, _) {
                              return FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _formatter.format(animatedValue),
                                  style: AppTheme.tabularStyle(
                                    fontSize: 40,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1.4,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // ── Tek Parça İnce Çizgili 4'lü Finansal Özet Barı ────
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 14,
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: _LedgerCell(
                                  title: 'income'.tr(ref),
                                  amount: _formatter.format(income),
                                  color: AppTheme.incomeColor,
                                ),
                              ),
                              VerticalDivider(
                                width: 1,
                                thickness: 1,
                                color: AppTheme.hairlineBorder(context),
                              ),
                              Expanded(
                                child: _LedgerCell(
                                  title: 'expense'.tr(ref),
                                  amount: _formatter.format(expense),
                                  color: AppTheme.expenseColor,
                                ),
                              ),
                              VerticalDivider(
                                width: 1,
                                thickness: 1,
                                color: AppTheme.hairlineBorder(context),
                              ),
                              Expanded(
                                child: _LedgerCell(
                                  title: 'debt'.tr(ref),
                                  amount: _formatter.format(debt),
                                  color: AppTheme.debtColor,
                                ),
                              ),
                              VerticalDivider(
                                width: 1,
                                thickness: 1,
                                color: AppTheme.hairlineBorder(context),
                              ),
                              Expanded(
                                child: _LedgerCell(
                                  title: 'investment'.tr(ref),
                                  amount: _formatter.format(investment),
                                  color: AppTheme.investmentColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // ── Günlük Seri & Canlı Alev Kartı ──────────────────────────
              const StaggeredEntrance(
                index: 1,
                child: StreakCard(),
              ),

              // ── Çerçeveli İnteraktif Grafik Kartı ───────────────────────
              if (hasAnyChartData)
                StaggeredEntrance(
                  index: 2,
                  child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _currentChartIndex == 0
                                    ? 'spending_dist'.tr(ref)
                                    : 'comparison'.tr(ref),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _ChartTabPill(
                                    icon: Icons.donut_large_rounded,
                                    selected: _currentChartIndex == 0,
                                    onTap: () => _switchChart(0),
                                  ),
                                  _ChartTabPill(
                                    icon: Icons.bar_chart_rounded,
                                    selected: _currentChartIndex == 1,
                                    onTap: () => _switchChart(1),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 220,
                          child: PageView(
                            controller: _pageController,
                            onPageChanged: (index) {
                              setState(() => _currentChartIndex = index);
                            },
                            children: [
                              _buildDonutChart(
                                context,
                                income: income,
                                expense: expense,
                                debt: debt,
                                investment: investment,
                                weeklySub: weeklySub,
                                monthlySub: monthlySub,
                                yearlySub: yearlySub,
                              ),
                              _buildBarChart(
                                context,
                                income: income,
                                expense: expense,
                                debt: debt,
                                investment: investment,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildLegendWrap(
                          income: income,
                          expense: expense,
                          debt: debt,
                          investment: investment,
                          weeklySub: weeklySub,
                          monthlySub: monthlySub,
                          yearlySub: yearlySub,
                        ),
                      ],
                    ),
                  ),
                ),
                )
              else
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 34,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.pie_chart_outline_rounded,
                          size: 44,
                          color: theme.colorScheme.outlineVariant,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'no_data'.tr(ref),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  List<({String label, double val, Color color})> _chartEntries({
    required double income,
    required double expense,
    required double debt,
    required double investment,
    required double weeklySub,
    required double monthlySub,
    required double yearlySub,
  }) {
    return <({String label, double val, Color color})>[
      if (income > 0)
        (label: 'income'.tr(ref), val: income, color: AppTheme.incomeColor),
      if (expense > 0)
        (label: 'expense'.tr(ref), val: expense, color: AppTheme.expenseColor),
      if (debt > 0)
        (label: 'debt'.tr(ref), val: debt, color: AppTheme.debtColor),
      if (investment > 0)
        (
          label: 'investment'.tr(ref),
          val: investment,
          color: AppTheme.investmentColor
        ),
      if (weeklySub > 0)
        (label: 'weekly'.tr(ref), val: weeklySub, color: Colors.purple),
      if (monthlySub > 0)
        (label: 'monthly'.tr(ref), val: monthlySub, color: Colors.orange),
      if (yearlySub > 0)
        (label: 'yearly'.tr(ref), val: yearlySub, color: Colors.teal),
    ];
  }

  Widget _buildDonutChart(
    BuildContext context, {
    required double income,
    required double expense,
    required double debt,
    required double investment,
    required double weeklySub,
    required double monthlySub,
    required double yearlySub,
  }) {
    final entries = _chartEntries(
      income: income,
      expense: expense,
      debt: debt,
      investment: investment,
      weeklySub: weeklySub,
      monthlySub: monthlySub,
      yearlySub: yearlySub,
    );
    final total = entries.fold<double>(0, (acc, e) => acc + e.val);
    final safeTouched =
        (_touchedPieIndex >= 0 && _touchedPieIndex < entries.length)
            ? _touchedPieIndex
            : -1;

    final sections = List<PieChartSectionData>.generate(entries.length, (i) {
      final entry = entries[i];
      final isSelected = i == safeTouched;
      final isDimmed = safeTouched != -1 && !isSelected;
      return PieChartSectionData(
        color: isDimmed ? entry.color.withValues(alpha: 0.35) : entry.color,
        value: entry.val,
        title: '',
        radius: isSelected ? 42 : 32,
      );
    });

    final theme = Theme.of(context);
    final activeEntry = safeTouched != -1 ? entries[safeTouched] : null;
    final centerTitle = activeEntry?.label ?? 'all'.tr(ref);
    final centerAmount = activeEntry?.val ?? total;
    final centerPct = activeEntry != null && total > 0
        ? ' · %${((activeEntry.val / total) * 100).round()}'
        : '';

    return Stack(
      alignment: Alignment.center,
      children: [
        PieChart(
          PieChartData(
            sectionsSpace: 3,
            centerSpaceRadius: 62,
            pieTouchData: PieTouchData(
              touchCallback: (FlTouchEvent event, pieTouchResponse) {
                if (!event.isInterestedForInteractions ||
                    pieTouchResponse == null ||
                    pieTouchResponse.touchedSection == null) {
                  if (event is FlTapUpEvent || event is FlPointerExitEvent) {
                    if (_touchedPieIndex != -1) {
                      setState(() => _touchedPieIndex = -1);
                    }
                  }
                  return;
                }
                final idx =
                    pieTouchResponse.touchedSection!.touchedSectionIndex;
                if (idx != _touchedPieIndex) {
                  if (idx >= 0) HapticFeedback.selectionClick();
                  setState(() => _touchedPieIndex = idx);
                }
              },
            ),
            sections: sections,
          ),
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutQuart,
        ),
        IgnorePointer(
          child: SizedBox(
            width: 116,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.92, end: 1.0).animate(anim),
                  child: child,
                ),
              ),
              child: Column(
                key: ValueKey<String>('$centerTitle-$centerAmount'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$centerTitle$centerPct',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: activeEntry?.color ??
                          theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _formatter.format(centerAmount),
                      style: AppTheme.tabularStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBarChart(
    BuildContext context, {
    required double income,
    required double expense,
    required double debt,
    required double investment,
  }) {
    final maxVal = [income, expense, debt, investment]
        .reduce((a, b) => a > b ? a : b);
    final safeMaxY = maxVal <= 0 ? 100.0 : maxVal * 1.25;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: safeMaxY,
          barTouchData: BarTouchData(
            enabled: true,
            touchCallback: (event, response) {
              if (!event.isInterestedForInteractions ||
                  response == null ||
                  response.spot == null) {
                if (_touchedBarIndex != -1) {
                  setState(() => _touchedBarIndex = -1);
                }
                return;
              }
              final idx = response.spot!.touchedBarGroupIndex;
              if (idx != _touchedBarIndex) {
                HapticFeedback.selectionClick();
                setState(() => _touchedBarIndex = idx);
              }
            },
            touchTooltipData: BarTouchTooltipData(
              tooltipBorderRadius: BorderRadius.circular(10),
              tooltipPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              getTooltipColor: (_) => theme.colorScheme.onSurface,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  _formatter.format(rod.toY),
                  AppTheme.tabularStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.surface,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (double value, TitleMeta meta) {
                  final label = switch (value.toInt()) {
                    0 => 'income'.tr(ref),
                    1 => 'expense'.tr(ref),
                    2 => 'debt'.tr(ref),
                    3 => 'investment'.tr(ref),
                    _ => '',
                  };
                  final isTouched = value.toInt() == _touchedBarIndex;
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontWeight:
                            isTouched ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 11.5,
                        color: isTouched
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: [
            _barGroup(0, income, AppTheme.incomeColor),
            _barGroup(1, expense, AppTheme.expenseColor),
            _barGroup(2, debt, AppTheme.debtColor),
            _barGroup(3, investment, AppTheme.investmentColor),
          ],
        ),
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutQuart,
      ),
    );
  }

  BarChartGroupData _barGroup(int x, double y, Color color) {
    final isSelected = x == _touchedBarIndex;
    final isDimmed = _touchedBarIndex != -1 && !isSelected;
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: isDimmed ? color.withValues(alpha: 0.38) : color,
          width: isSelected ? 28 : 24,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
      ],
    );
  }

  Widget _buildLegendWrap({
    required double income,
    required double expense,
    required double debt,
    required double investment,
    required double weeklySub,
    required double monthlySub,
    required double yearlySub,
  }) {
    final entries = _chartEntries(
      income: income,
      expense: expense,
      debt: debt,
      investment: investment,
      weeklySub: weeklySub,
      monthlySub: monthlySub,
      yearlySub: yearlySub,
    );
    final total = entries.fold<double>(0, (acc, e) => acc + e.val);
    if (total <= 0) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: List.generate(entries.length, (i) {
        final e = entries[i];
        final pct = ((e.val / total) * 100).round();
        final isSelected = _currentChartIndex == 0 && _touchedPieIndex == i;
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            if (_currentChartIndex != 0) _switchChart(0);
            HapticFeedback.selectionClick();
            setState(() {
              _touchedPieIndex = _touchedPieIndex == i ? -1 : i;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: e.color.withValues(alpha: isSelected ? 0.24 : 0.11),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected
                    ? e.color.withValues(alpha: 0.7)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: e.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${e.label} · %$pct',
                  style: AppTheme.tabularStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: e.color,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _LedgerCell extends StatelessWidget {
  final String title;
  final String amount;
  final Color color;

  const _LedgerCell({
    required this.title,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: AppTheme.tabularStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartTabPill extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ChartTabPill({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? theme.colorScheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(
          icon,
          size: 18,
          color: selected
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;

  const _AlertBanner({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
