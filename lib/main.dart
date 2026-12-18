import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/app_environment.dart';
import 'core/constants/app_config.dart';
import 'core/firebase/firebase_initializer.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/common/providers/language_provider.dart';
import 'features/common/providers/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppEnvironment.validate();
  await FirebaseInitializer.initializeIfNeeded();
  runApp(
    const ProviderScope(
      child: MurlidharCeramicApp(),
    ),
  );
}

class MurlidharCeramicApp extends ConsumerWidget {
  const MurlidharCeramicApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final langCode = ref.watch(languageProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      locale: Locale(langCode),
      supportedLocales: const [
        Locale('gu', 'IN'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
