import 'package:inkleaf/app/presentation/styles/theme.dart';
import 'package:inkleaf/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:inkleaf/app/routes/app_router.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: appRouter,
      theme: themeData,
      localizationsDelegates: const [
        AppLocalizations.delegate, // Add this line
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'), // English
        Locale('es'), // Spanish
      ],
    );
  }
}
