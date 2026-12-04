import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:family_budget_app/core/theme/app_theme.dart';
import 'package:family_budget_app/core/theme/theme_provider.dart';
import 'package:family_budget_app/core/utils/app_motion.dart';
import 'package:family_budget_app/presentation/providers/auth_provider.dart';
import 'package:family_budget_app/presentation/providers/current_day_provider.dart';
import 'package:family_budget_app/presentation/providers/language_provider.dart';
import 'package:family_budget_app/presentation/screens/account_profile_screen.dart';
import 'package:family_budget_app/presentation/screens/bank_debts_screen.dart';
import 'package:family_budget_app/presentation/screens/budget_limits_screen.dart';
import 'package:family_budget_app/presentation/screens/dashboard_screen.dart';
import 'package:family_budget_app/presentation/screens/family_management_screen.dart';
import 'package:family_budget_app/presentation/screens/goals_screen.dart';
import 'package:family_budget_app/presentation/screens/market_screen.dart';
import 'package:family_budget_app/presentation/screens/subscriptions_screen.dart';
import 'package:family_budget_app/presentation/screens/transaction_history_screen.dart';
import 'package:family_budget_app/presentation/screens/transactions_screen.dart';
import 'package:family_budget_app/presentation/widgets/login_wall_bottom_sheet.dart';
import 'package:family_budget_app/presentation/widgets/receipt_review_sheet.dart';
import 'package:family_budget_app/presentation/widgets/streak_card.dart';
import 'package:family_budget_app/presentation/widgets/streak_detail_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  int _previousIndex = 0;
  late AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initDeepLinks();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Ertesi gün arka plandan dönüldüğünde bugünün tarihini anında senkronize et
      ref.read(currentDayProvider.notifier).refreshIfNeeded();
    }
  }

  Future<void> _initDeepLinks() async {
    _appLinks = AppLinks();
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _handleDeepLink(initialUri);
      }
    } catch (e) {
      debugPrint('Deep link init error: $e');
    }

    _linkSubscription = _appLinks.uriLinkStream.listen(
      (uri) => _handleDeepLink(uri),
      onError: (err) => debugPrint('Deep link error: $err'),
    );
  }

  void _handleDeepLink(Uri uri) {
    if (uri.scheme == 'familybudget' && uri.host == 'join') {
      final code = uri.queryParameters['code'];
      if (code != null && mounted) {
        _joinFamilyWithCode(code);
      }
    }
  }

  Future<void> _joinFamilyWithCode(String code) async {
    try {
      await ref.read(authProvider.notifier).joinFamily(code);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('joined_family_success'.tr(ref)),
            backgroundColor: AppTheme.incomeColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${'error'.tr(ref)} $e'),
            backgroundColor: AppTheme.expenseColor,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _linkSubscription?.cancel();
    super.dispose();
  }

  static const List<Widget> _screens = [
    DashboardScreen(),
    TransactionsScreen(),
    GoalsScreen(),
    SubscriptionsScreen(),
  ];

  void _showThemeSelector() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('theme_selection'.tr(ref)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text('night_blue'.tr(ref)),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFF0B0D12),
                    child: Icon(Icons.circle, size: 12, color: Color(0xFFD8AE5E)),
                  ),
                  onTap: () {
                    ref
                        .read(themeProvider.notifier)
                        .changeTheme(AppThemeType.midnightBlue);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  title: Text('maroon'.tr(ref)),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFF231015),
                    child: Icon(Icons.circle, size: 12, color: Color(0xFFE29578)),
                  ),
                  onTap: () {
                    ref
                        .read(themeProvider.notifier)
                        .changeTheme(AppThemeType.maroon);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  title: Text('marble_white'.tr(ref)),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFF1B1C20),
                    child: Icon(Icons.circle, size: 12, color: Color(0xFFF2EFE9)),
                  ),
                  onTap: () {
                    ref
                        .read(themeProvider.notifier)
                        .changeTheme(AppThemeType.marbleWhite);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  title: Text('royal_pearl'.tr(ref)),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFF5F1E8),
                    child: Icon(Icons.circle, size: 12, color: Color(0xFF8C5E1A)),
                  ),
                  onTap: () {
                    ref
                        .read(themeProvider.notifier)
                        .changeTheme(AppThemeType.royalPearl);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  title: Text('baroque_moss'.tr(ref)),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFF17221C),
                    child: Icon(Icons.circle, size: 12, color: Color(0xFF8CC099)),
                  ),
                  onTap: () {
                    ref
                        .read(themeProvider.notifier)
                        .changeTheme(AppThemeType.baroqueMoss);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  title: Text('ocean_blue'.tr(ref)),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFEEF3F6),
                    child: Icon(Icons.circle, size: 12, color: Color(0xFF0B4F6C)),
                  ),
                  onTap: () {
                    ref
                        .read(themeProvider.notifier)
                        .changeTheme(AppThemeType.oceanBlue);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  title: Text('emerald_green'.tr(ref)),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFF1F6F3),
                    child: Icon(Icons.circle, size: 12, color: Color(0xFF146C43)),
                  ),
                  onTap: () {
                    ref
                        .read(themeProvider.notifier)
                        .changeTheme(AppThemeType.emeraldGreen);
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showLanguageSelector() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('language'.tr(ref)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: const Text(
                    'TR',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                ),
                title: const Text(
                  'Türkçe',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  ref.read(languageProvider.notifier).setLanguage('tr');
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade300),
                  ),
                  child: const Text(
                    'EN',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ),
                title: const Text(
                  'English',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  ref.read(languageProvider.notifier).setLanguage('en');
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _initials(AuthState authState) {
    final name = (authState.userName ?? '').trim();
    if (authState.isGuest || name.isEmpty) return '';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final String appTitle = 'app_title'.tr(ref);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final initials = _initials(authState);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: Row(
          children: [
            Flexible(
              child: Text(
                appTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            if (!authState.isGuest && authState.activePlan == 'family') ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'family_plan'.tr(ref),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          const StreakAppBarBadge(),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                HapticFeedback.selectionClick();
                if (authState.isGuest) {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (context) => LoginWallBottomSheet(
                      onSuccess: () {
                        Navigator.push(
                          context,
                          SlideFadePageRoute(
                            builder: (context) => const AccountProfileScreen(),
                          ),
                        );
                      },
                      initialIsLogin: true,
                    ),
                  );
                } else {
                  Navigator.push(
                    context,
                    SlideFadePageRoute(
                      builder: (context) => const AccountProfileScreen(),
                    ),
                  );
                }
              },
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(
                    alpha: isDark ? 0.22 : 0.13,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: initials.isNotEmpty
                    ? Text(
                        initials,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? Colors.white
                              : theme.colorScheme.primary,
                        ),
                      )
                    : Icon(
                        Icons.person_outline_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
              ),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: theme.colorScheme.surface,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
            children: [
              // ── Modern Profil Üst Kartı ─────────────────────────────────
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      theme.colorScheme.primary.withValues(
                        alpha: isDark ? 0.26 : 0.14,
                      ),
                      theme.colorScheme.surface,
                    ],
                  ),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.22),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: initials.isNotEmpty
                          ? Text(
                              initials,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onPrimary,
                              ),
                            )
                          : Icon(
                              Icons.person_outline_rounded,
                              color: theme.colorScheme.onPrimary,
                              size: 24,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            authState.isGuest
                                ? 'guest_user'.tr(ref)
                                : (authState.userName ?? 'hello'.tr(ref)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            authState.isGuest
                                ? 'login_to_sync'.tr(ref)
                                : (authState.userEmail ?? ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (authState.isGuest)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(24),
                          ),
                        ),
                        builder: (context) => LoginWallBottomSheet(
                          onSuccess: () {},
                          initialIsLogin: true,
                        ),
                      );
                    },
                    icon: const Icon(Icons.login),
                    label: Text('login_or_register'.tr(ref)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: Text('home'.tr(ref)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() {
                    _previousIndex = _currentIndex;
                    _currentIndex = 0;
                  });
                },
              ),
              ListTile(
                leading: const Icon(Icons.history_rounded),
                title: Text('past_transactions'.tr(ref)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    SlideFadePageRoute(
                      builder: (context) => const TransactionHistoryScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.document_scanner_rounded,
                  color: AppTheme.investmentColor,
                ),
                title: Text('scan_receipt'.tr(ref)),
                onTap: () {
                  Navigator.pop(context);
                  checkGuestAndProceed(
                    context,
                    ref,
                    () => showReceiptScannerFlow(context, ref),
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.local_fire_department_rounded,
                  color: Color(0xFFEA580C),
                ),
                title: Text('streak_and_reminders'.tr(ref)),
                onTap: () {
                  Navigator.pop(context);
                  showStreakDetailSheet(context, ref);
                },
              ),
              ListTile(
                leading: const Icon(Icons.account_balance_outlined),
                title: Text('bank_debts'.tr(ref)),
                onTap: () {
                  Navigator.pop(context);
                  checkGuestAndProceed(
                    context,
                    ref,
                    () => Navigator.push(
                      context,
                      SlideFadePageRoute(
                        builder: (context) => const BankDebtsScreen(),
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.show_chart_rounded),
                title: Text('markets'.tr(ref)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    SlideFadePageRoute(
                      builder: (context) => const MarketScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.tune_rounded),
                title: Text('budget_limits'.tr(ref)),
                onTap: () {
                  Navigator.pop(context);
                  checkGuestAndProceed(
                    context,
                    ref,
                    () => Navigator.push(
                      context,
                      SlideFadePageRoute(
                        builder: (context) => const BudgetLimitsScreen(),
                      ),
                    ),
                  );
                },
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Text(
                  'family_profile'.tr(ref),
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.group_outlined),
                title: Text('manage_family'.tr(ref)),
                onTap: () {
                  Navigator.pop(context);
                  checkGuestAndProceed(
                    context,
                    ref,
                    () => Navigator.push(
                      context,
                      SlideFadePageRoute(
                        builder: (context) => const FamilyManagementScreen(),
                      ),
                    ),
                  );
                },
              ),
              if (!authState.isGuest)
                Column(
                  children: [
                    RadioListTile<String>(
                      title: Text('personal_plan'.tr(ref)),
                      value: 'personal',
                      groupValue: authState.activePlan,
                      onChanged: (val) {
                        if (val != null) {
                          ref.read(authProvider.notifier).switchPlan(val);
                        }
                      },
                    ),
                    RadioListTile<String>(
                      title: Text('family_plan'.tr(ref)),
                      value: 'family',
                      groupValue: authState.activePlan,
                      onChanged: (val) {
                        if (val != null) {
                          ref.read(authProvider.notifier).switchPlan(val);
                        }
                      },
                    ),
                  ],
                ),
              const Divider(),
              if (!authState.isGuest)
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: Text(
                    'logout'.tr(ref),
                    style: const TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    ref.read(authProvider.notifier).logout();
                  },
                ),
              ListTile(
                leading: const Icon(Icons.palette),
                title: Text('themes'.tr(ref)),
                onTap: () {
                  Navigator.pop(context);
                  _showThemeSelector();
                },
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text('language'.tr(ref)),
                onTap: () {
                  Navigator.pop(context);
                  _showLanguageSelector();
                },
              ),
            ],
          ),
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutQuart,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final isIncoming = child.key == ValueKey<int>(_currentIndex);
          final direction = _currentIndex >= _previousIndex ? 1.0 : -1.0;
          final beginOffset = Offset(
            isIncoming ? 0.06 * direction : -0.04 * direction,
            0,
          );
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: beginOffset,
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: KeyedSubtree(
          key: ValueKey<int>(_currentIndex),
          child: _screens[_currentIndex],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: AppTheme.hairlineBorder(context)),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            if (_currentIndex != index) {
              HapticFeedback.selectionClick();
              setState(() {
                _previousIndex = _currentIndex;
                _currentIndex = index;
              });
            }
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.dashboard_outlined),
              selectedIcon: const Icon(Icons.dashboard_rounded),
              label: 'summary'.tr(ref),
            ),
            NavigationDestination(
              icon: const Icon(Icons.receipt_long_outlined),
              selectedIcon: const Icon(Icons.receipt_long_rounded),
              label: 'transactions'.tr(ref),
            ),
            NavigationDestination(
              icon: const Icon(Icons.flag_outlined),
              selectedIcon: const Icon(Icons.flag_rounded),
              label: 'goals'.tr(ref),
            ),
            NavigationDestination(
              icon: const Icon(Icons.subscriptions_outlined),
              selectedIcon: const Icon(Icons.subscriptions_rounded),
              label: 'subscriptions_title'.tr(ref),
            ),
          ],
        ),
      ),
    );
  }
}
