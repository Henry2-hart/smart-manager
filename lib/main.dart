import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/localization/app_localizations.dart';
import 'core/premium/billing_service.dart';
import 'core/premium/premium_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'firebase_options.dart';

String? firebaseStartupError;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final languageCode = preferences.getString('language_code') ?? 'en';
  final themeController = AppThemeController(
    isDark: preferences.getBool(AppThemeController.preferenceKey) ?? false,
    preferences: preferences,
  );
  final languageController = AppLanguageController(
    locale: AppLocalizations.supportedLocales.firstWhere(
      (locale) => locale.languageCode == languageCode,
      orElse: () => const Locale('en'),
    ),
    preferences: preferences,
  );
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on FirebaseException {
    firebaseStartupError = 'startupFailed';
  } on UnsupportedError {
    firebaseStartupError = 'startupFailed';
  }
  final premiumService = PremiumService(preferences: preferences);
  await premiumService.initialize();
  // Subscribe to Play purchase updates before the first screen is shown.
  unawaited(BillingService.instance.initialize(premium: premiumService));

  runApp(
    SmartManagerApp(
      firebaseError: firebaseStartupError,
      languageController: languageController,
      themeController: themeController,
      premiumService: premiumService,
    ),
  );
}

class SmartManagerApp extends StatefulWidget {
  const SmartManagerApp({
    super.key,
    required this.languageController,
    required this.themeController,
    required this.premiumService,
    this.firebaseError,
  });

  final AppLanguageController languageController;
  final AppThemeController themeController;
  final PremiumService premiumService;
  final String? firebaseError;

  @override
  State<SmartManagerApp> createState() => _SmartManagerAppState();
}

class _SmartManagerAppState extends State<SmartManagerApp> {
  late final Future<Widget> startScreen;

  @override
  void initState() {
    super.initState();
    startScreen = _getStartScreen();
  }

  Future<Widget> _getStartScreen() async {
    final preferences = await SharedPreferences.getInstance();
    final onboardingComplete =
        preferences.getBool('onboarding_complete') ?? false;
    if (!onboardingComplete) {
      return OnboardingScreen(firebaseError: widget.firebaseError);
    }
    return AuthGate(startupError: widget.firebaseError);
  }

  void _retryStartup() {
    setState(() => startScreen = _getStartScreen());
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.themeController,
      builder: (context, _) => AnimatedBuilder(
        animation: widget.languageController,
        builder: (context, _) => MaterialApp(
          title: 'Smart Manager',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: widget.themeController.themeMode,
          locale: widget.languageController.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => AppThemeScope(
            controller: widget.themeController,
            child: AppLanguageScope(
              controller: widget.languageController,
              child: PremiumScope(
                service: widget.premiumService,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
          home: FutureBuilder<Widget>(
            future: startScreen,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Scaffold(
                  body: SafeArea(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 48,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              context.tr('startupFailed'),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 20),
                            FilledButton.icon(
                              onPressed: _retryStartup,
                              icon: const Icon(Icons.refresh_rounded),
                              label: Text(context.tr('tryAgain')),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const _StartupSplash();
              }
              return snapshot.data!;
            },
          ),
        ),
      ),
    );
  }
}

class _StartupSplash extends StatefulWidget {
  const _StartupSplash();

  @override
  State<_StartupSplash> createState() => _StartupSplashState();
}

class _StartupSplashState extends State<_StartupSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void dispose() {
    entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF071A33), Color(0xFF0B3150), Color(0xFF071A33)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -120,
            right: -100,
            child: _GlowOrb(size: 340, color: Color(0xFF087F5B)),
          ),
          Positioned(
            bottom: -170,
            left: -130,
            child: _GlowOrb(size: 420, color: Color(0xFF2563EB)),
          ),
          Center(
            child: FadeTransition(
              opacity: CurvedAnimation(parent: entrance, curve: Curves.easeOut),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.88, end: 1).animate(
                  CurvedAnimation(parent: entrance, curve: Curves.easeOutBack),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/logo.png',
                      width: 220,
                      height: 220,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox(
                        width: 220,
                        height: 220,
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 92,
                          color: Color(0xFFFFC629),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    const Text(
                      'SMART MANAGER',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.8,
                      ),
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'Plan  •  Track  •  Grow',
                      style: TextStyle(
                        color: Color(0xFFFFD45C),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 38),
                    SizedBox(
                      width: 190,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: const LinearProgressIndicator(
                          minHeight: 4,
                          color: Color(0xFFFFC629),
                          backgroundColor: Color(0x445B7893),
                        ),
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
  );
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: 0.2), color.withValues(alpha: 0)],
        ),
      ),
    ),
  );
}
