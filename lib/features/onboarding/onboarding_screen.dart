import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.firebaseError});

  final String? firebaseError;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final controller = PageController();
  int index = 0;
  bool _saving = false;

  Future<void> chooseLanguage(Locale locale) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await AppLanguageScope.of(context).setLocale(locale);
      if (!mounted) return;
      await controller.nextPage(
        duration: const Duration(milliseconds: 560),
        curve: Curves.easeInOutCubic,
      );
    } catch (error) {
      debugPrint('Onboarding language could not be saved: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('onboardingSaveFailed'))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static const pages = [
    (
      title: 'onboardingIncomeTitle',
      subtitle: 'onboardingIncomeBody',
      icon: Icons.trending_up_rounded,
      color: AppTheme.emerald,
    ),
    (
      title: 'onboardingExpenseTitle',
      subtitle: 'onboardingExpenseBody',
      icon: Icons.receipt_long_rounded,
      color: AppTheme.gold,
    ),
    (
      title: 'onboardingReportsTitle',
      subtitle: 'onboardingReportsBody',
      icon: Icons.description_rounded,
      color: AppTheme.emerald,
    ),
  ];

  Future<void> finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setBool('onboarding_complete', true);
      if (!saved) throw StateError('Onboarding state could not be saved.');
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => AuthGate(startupError: widget.firebaseError),
        ),
      );
    } catch (error) {
      debugPrint('Onboarding could not be completed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('onboardingSaveFailed'))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: index == 0
                  ? const SizedBox.shrink()
                  : Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _saving ? null : finish,
                        child: Text(context.tr('skip')),
                      ),
                    ),
            ),
            Expanded(
              child: PageView.builder(
                controller: controller,
                itemCount: pages.length + 1,
                physics: index == 0
                    ? const NeverScrollableScrollPhysics()
                    : const PageScrollPhysics(),
                onPageChanged: (value) => setState(() => index = value),
                itemBuilder: (_, pageIndex) {
                  if (pageIndex == 0) {
                    return _LanguageSelectionPage(
                      onSelected: chooseLanguage,
                      isSaving: _saving,
                    );
                  }
                  final page = pages[pageIndex - 1];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOutBack,
                          width: 204,
                          height: 204,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                page.color.withValues(alpha: 0.18),
                                page.color.withValues(alpha: 0.06),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(56),
                            border: Border.all(
                              color: page.color.withValues(alpha: 0.12),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: page.color.withValues(alpha: 0.10),
                                blurRadius: 34,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Icon(page.icon, size: 88, color: page.color),
                        ),
                        const SizedBox(height: 40),
                        Text(
                          context.tr(page.title),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineLarge
                              ?.copyWith(fontSize: 30),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: page.color,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          context.tr(page.subtitle),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                            height: 1.5,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (index > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  pages.length,
                  (dot) => AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    width: dot == index - 1 ? 24 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: dot == index - 1
                          ? pages[index - 1].color
                          : Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: () {
                      if (_saving) return;
                      if (index == pages.length) {
                        finish();
                      } else {
                        controller.nextPage(
                          duration: const Duration(milliseconds: 560),
                          curve: Curves.easeInOutCubic,
                        );
                      }
                    },
                    child: Text(
                      index == pages.length
                          ? context.tr('getStarted')
                          : context.tr('next'),
                    ),
                  ),
                ),
              ),
            ] else
              const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _LanguageSelectionPage extends StatelessWidget {
  const _LanguageSelectionPage({
    required this.onSelected,
    required this.isSaving,
  });

  final ValueChanged<Locale> onSelected;
  final bool isSaving;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        color: AppTheme.emerald.withValues(alpha: 0.10),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.translate_rounded,
                        size: 48,
                        color: AppTheme.emerald,
                      ),
                    ),
                    const SizedBox(height: 30),
                    Text(
                      context.tr('chooseLanguage'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr('languageIntro'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 32),
                    _LanguageOption(
                      title: context.tr('english'),
                      subtitle: 'English',
                      onTap: isSaving
                          ? null
                          : () => onSelected(const Locale('en')),
                    ),
                    const SizedBox(height: 12),
                    _LanguageOption(
                      title: context.tr('swahili'),
                      subtitle: 'Kiswahili',
                      onTap: isSaving
                          ? null
                          : () => onSelected(const Locale('sw')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 68,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Row(
          children: [
            const Icon(Icons.language_rounded),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_rounded, size: 20),
          ],
        ),
      ),
    );
  }
}
