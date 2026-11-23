import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_manager/core/localization/app_localizations.dart';
import 'package:smart_manager/features/onboarding/onboarding_screen.dart';

void main() {
  testWidgets('choosing Kiswahili saves it and advances onboarding', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final languageController = AppLanguageController(
      locale: const Locale('en'),
      preferences: preferences,
    );

    await tester.pumpWidget(
      AnimatedBuilder(
        animation: languageController,
        builder: (context, _) => MaterialApp(
          locale: languageController.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: AppLanguageScope(
            controller: languageController,
            child: const OnboardingScreen(),
          ),
        ),
      ),
    );

    final scaffoldSize = tester.getSize(find.byType(Scaffold));
    final option = find.widgetWithText(OutlinedButton, 'English').first;
    final optionSize = tester.getSize(option);
    final optionCenter = tester.getCenter(option);
    expect(optionSize.width, lessThan(scaffoldSize.width * 0.75));
    expect(optionCenter.dx, closeTo(scaffoldSize.width / 2, 0.1));

    await tester.tap(find.widgetWithText(OutlinedButton, 'Kiswahili').first);
    await tester.pumpAndSettle();

    expect(languageController.locale, const Locale('sw'));
    expect(preferences.getString('language_code'), 'sw');
    expect(find.text('Simamia mapato ya kila siku'), findsOneWidget);
  });
}
