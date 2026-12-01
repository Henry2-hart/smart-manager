import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/data/local_financial_store.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/financial_transaction.dart';
import '../../core/premium/premium_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/summary_card.dart';
import '../auth/auth_screen.dart';
import '../premium/premium_screen.dart';
import '../transactions/add_transaction_screen.dart';
import '../transactions/transactions_screen.dart';
import 'business_screens.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final store = LocalFinancialStore();
  DateTime selectedDate = DateTime.now();
  List<FinancialTransaction> transactions = [];
  bool loading = true;
  bool _loadFailed = false;
  late PremiumService _premium;
  bool _premiumAttached = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_premiumAttached) return;
    _premiumAttached = true;
    _premium = PremiumScope.of(context);
    _premium.addListener(_onPremiumChanged);
  }

  void _onPremiumChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    if (_premiumAttached) _premium.removeListener(_onPremiumChanged);
    super.dispose();
  }

  Future<void> load() async {
    if (mounted && transactions.isEmpty) {
      setState(() {
        loading = true;
        _loadFailed = false;
      });
    }
    try {
      final values = await store.getTransactions();
      if (!mounted) return;
      setState(() {
        transactions = values;
        loading = false;
        _loadFailed = false;
      });
    } catch (error) {
      debugPrint('Dashboard transactions could not be loaded: $error');
      if (!mounted) return;
      setState(() {
        loading = false;
        _loadFailed = true;
      });
    }
  }

  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _timeGreeting(BuildContext context) {
    final hour = DateTime.now().hour;
    final key = hour < 12
        ? 'goodMorning'
        : hour < 17
        ? 'goodAfternoon'
        : 'goodEvening';
    return context.tr(key);
  }

  void openTransactions() {
    Navigator.of(context).pop();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const TransactionsScreen()));
  }

  void openBuses() {
    Navigator.of(context).pop();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const BusesScreen()));
  }

  void openReports() {
    Navigator.of(context).pop();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ReportsScreen()));
  }

  void openPremium() {
    Navigator.of(context).pop();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const PremiumScreen()));
  }

  Future<void> openSettings() async {
    Navigator.of(context).pop();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const _SettingsScreen()));
  }

  void openSignIn() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthGate()),
      (_) => false,
    );
  }

  Future<void> _addTransaction(TransactionKind kind) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddTransactionScreen(kind: kind)),
    );
    await load();
  }

  Future<void> signOut() async {
    try {
      if (Firebase.apps.isNotEmpty) {
        await FirebaseAuth.instance.signOut();
      } else if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthGate()),
          (_) => false,
        );
      }
    } on FirebaseAuthException {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.tr('signOutFailed'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final user = Firebase.apps.isNotEmpty
        ? FirebaseAuth.instance.currentUser
        : null;
    final userName = user?.displayName?.trim();
    final accountName = userName?.isNotEmpty == true
        ? userName!
        : user?.isAnonymous == true
        ? context.tr('guestAccount')
        : user?.email ?? context.tr('appName');
    final initials = _userInitials(
      userName,
      user?.email,
      isAnonymous: user?.isAnonymous ?? false,
    );
    final dayTransactions = transactions
        .where((item) => sameDay(item.date, selectedDate))
        .toList();
    final income = dayTransactions
        .where((item) => item.kind == TransactionKind.income)
        .fold<double>(0, (total, item) => total + item.amount);
    final expense = dayTransactions
        .where((item) => item.kind == TransactionKind.expense)
        .fold<double>(0, (total, item) => total + item.amount);
    final dateLocale = Localizations.localeOf(context).languageCode == 'sw'
        ? 'sw_TZ'
        : 'en_TZ';
    final currency = NumberFormat.currency(
      locale: dateLocale,
      symbol: 'TZS ',
      decimalDigits: 0,
    );

    return Scaffold(
      drawer: _AppDrawer(
        onDashboard: () => Navigator.of(context).pop(),
        onTransactions: openTransactions,
        onBuses: openBuses,
        onReports: openReports,
        onPremium: openPremium,
        onSettings: openSettings,
        onSignIn: openSignIn,
        onSignOut: signOut,
        isPremium: _premium.isPremium,
        signedIn: user != null,
        isGuest: user?.isAnonymous ?? false,
        accountName: accountName,
        accountEmail: user?.email,
        initials: initials,
      ),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              userName == null || userName.isEmpty
                  ? _timeGreeting(context)
                  : '${context.tr('hello')}, ${userName.split(' ').first}',
            ),
            Text(
              DateFormat('EEEE, d MMMM', dateLocale).format(selectedDate),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (date != null) setState(() => selectedDate = date);
            },
            icon: const Icon(Icons.calendar_month_outlined),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            tooltip: context.tr('accountOptions'),
            onSelected: (value) {
              if (value == 'signOut') signOut();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'signOut',
                child: Row(
                  children: [
                    const Icon(Icons.logout_rounded, size: 18),
                    const SizedBox(width: 10),
                    Text(
                      Firebase.apps.isNotEmpty &&
                              FirebaseAuth.instance.currentUser?.isAnonymous ==
                                  true
                          ? context.tr('endGuestSession')
                          : context.tr('signOut'),
                    ),
                  ],
                ),
              ),
            ],
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppTheme.deepGreen,
              foregroundColor: Colors.white,
              child: Text(
                initials,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: _loadFailed
          ? ErrorState(
              message: context.tr('dataLoadFailed'),
              retryLabel: context.tr('tryAgain'),
              onRetry: () => unawaited(load()),
            )
          : RefreshIndicator(
              onRefresh: load,
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: SummaryCard(
                                title: context.tr('income'),
                                value: currency.format(income),
                                icon: Icons.arrow_downward_rounded,
                                color: AppTheme.emerald,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: SummaryCard(
                                title: context.tr('expenses'),
                                value: currency.format(expense),
                                icon: Icons.arrow_upward_rounded,
                                color: AppTheme.gold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [AppTheme.deepGreen, AppTheme.emerald],
                            ),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.deepGreen.withValues(
                                  alpha: 0.18,
                                ),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: Stack(
                              children: [
                                Positioned(
                                  right: -14,
                                  bottom: -24,
                                  child: Icon(
                                    Icons.auto_graph_rounded,
                                    size: 132,
                                    color: Colors.white.withValues(alpha: 0.07),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              context.tr('netProfit'),
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.78,
                                                ),
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 7),
                                            Text(
                                              currency.format(income - expense),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 25,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.4,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 9,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.13,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withValues(
                                              alpha: 0.12,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.shield_outlined,
                                              color: Colors.white,
                                              size: 17,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              context.tr('onDevice'),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          context.tr('quickActions'),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.55,
                          children: [
                            _ActionButton(
                              label: context.tr('recordIncome'),
                              icon: Icons.add_card_rounded,
                              color: AppTheme.emerald,
                              onTap: () =>
                                  _addTransaction(TransactionKind.income),
                            ),
                            _ActionButton(
                              label: context.tr('recordExpense'),
                              icon: Icons.receipt_long_outlined,
                              color: AppTheme.gold,
                              onTap: () =>
                                  _addTransaction(TransactionKind.expense),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              context.tr('recentTransactions'),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const TransactionsScreen(),
                                ),
                              ),
                              child: Text(context.tr('viewAll')),
                            ),
                          ],
                        ),
                        if (dayTransactions.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: colors.outlineVariant),
                            ),
                            child: Column(
                              children: [
                                Icon(Icons.receipt_long_outlined, size: 40),
                                SizedBox(height: 8),
                                Text(context.tr('noTransactionsForDate')),
                              ],
                            ),
                          )
                        else
                          ...dayTransactions
                              .take(5)
                              .map(
                                (transaction) => _TransactionTile(
                                  transaction: transaction,
                                  currency: currency,
                                  locale: dateLocale,
                                ),
                              ),
                      ],
                    ),
            ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer({
    required this.onDashboard,
    required this.onTransactions,
    required this.onBuses,
    required this.onReports,
    required this.onPremium,
    required this.onSettings,
    required this.onSignIn,
    required this.onSignOut,
    required this.isPremium,
    required this.signedIn,
    required this.isGuest,
    required this.accountName,
    required this.initials,
    this.accountEmail,
  });

  final VoidCallback onDashboard;
  final VoidCallback onTransactions;
  final VoidCallback onBuses;
  final VoidCallback onReports;
  final VoidCallback onPremium;
  final VoidCallback onSettings;
  final VoidCallback onSignIn;
  final VoidCallback onSignOut;
  final bool isPremium;
  final bool signedIn;
  final bool isGuest;
  final String accountName;
  final String? accountEmail;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 16, 24),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppTheme.deepGreen,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          accountName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                accountEmail ?? context.tr('navigation'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            if (isPremium) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.gold.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  context.tr('premium'),
                                  style: const TextStyle(
                                    color: Color(0xFF8A5A00),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 8),
            _DrawerItem(
              icon: Icons.dashboard_outlined,
              label: context.tr('dashboard'),
              selected: true,
              onTap: onDashboard,
            ),
            _DrawerItem(
              icon: Icons.swap_horiz_rounded,
              label: context.tr('transactions'),
              onTap: onTransactions,
            ),
            _DrawerItem(
              icon: Icons.directions_bus_outlined,
              label: context.tr('buses'),
              onTap: onBuses,
            ),
            _DrawerItem(
              icon: Icons.description_outlined,
              label: context.tr('reports'),
              onTap: onReports,
            ),
            _DrawerItem(
              icon: Icons.tune_rounded,
              label: context.tr('settings'),
              onTap: onSettings,
            ),
            _DrawerItem(
              icon: isPremium ? Icons.diamond : Icons.diamond_outlined,
              label: isPremium
                  ? context.tr('premium')
                  : context.tr('goPremium'),
              selected: isPremium,
              onTap: onPremium,
            ),
            const Spacer(),
            const Divider(height: 1),
            _DrawerItem(
              icon: signedIn ? Icons.logout_rounded : Icons.login_rounded,
              label: signedIn
                  ? (isGuest
                        ? context.tr('endGuestSession')
                        : context.tr('signOut'))
                  : context.tr('signIn'),
              onTap: () {
                Navigator.of(context).pop();
                if (signedIn) {
                  onSignOut();
                } else {
                  onSignIn();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      selected: selected,
      selectedColor: AppTheme.emerald,
      selectedTileColor: AppTheme.emerald.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      onTap: onTap,
    );
  }
}

class _SettingsScreen extends StatelessWidget {
  const _SettingsScreen();

  @override
  Widget build(BuildContext context) {
    final themeController = AppThemeScope.of(context);
    final locale = Localizations.localeOf(context);
    final languageController = AppLanguageScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            Text(
              context.tr('appearance'),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            AnimatedBuilder(
              animation: themeController,
              builder: (context, _) => SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                secondary: Icon(
                  themeController.isDark
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: Text(context.tr('darkMode')),
                subtitle: Text(context.tr('darkModeDescription')),
                value: themeController.isDark,
                onChanged: (value) async {
                  try {
                    await themeController.setDarkMode(value);
                  } catch (_) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.tr('themeSaveFailed'))),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 24),
            Text(
              context.tr('language'),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<Locale>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: const Locale('en'),
                  label: Text(context.tr('english')),
                ),
                ButtonSegment(
                  value: const Locale('sw'),
                  label: Text(context.tr('swahili')),
                ),
              ],
              selected: {Locale(locale.languageCode)},
              onSelectionChanged: (selection) async {
                try {
                  await languageController.setLocale(selection.first);
                } catch (_) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.tr('themeSaveFailed'))),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _userInitials(
  String? displayName,
  String? email, {
  required bool isAnonymous,
}) {
  if (isAnonymous) return 'G';
  var source = displayName?.trim() ?? '';
  if (source.isEmpty) {
    source =
        email?.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ').trim() ?? '';
  }
  if (source.isEmpty) return 'SM';
  final parts = source
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.length > 1) {
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
  final single = parts.first;
  return single.substring(0, single.length > 1 ? 2 : 1).toUpperCase();
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 18, color: colors.outline),
          ],
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.transaction,
    required this.currency,
    required this.locale,
  });

  final FinancialTransaction transaction;
  final NumberFormat currency;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: transaction.color.withValues(alpha: 0.12),
            child: Icon(transaction.icon, color: transaction.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.trCategory(transaction.category),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${transaction.busId} · ${DateFormat('HH:mm', locale).format(transaction.date)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${transaction.kind == TransactionKind.income ? '+' : '-'}${currency.format(transaction.amount)}',
            style: TextStyle(
              color: transaction.color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
