import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'pages/splash_page.dart';
import 'providers/profile_provider.dart';
import 'providers/sleep_provider.dart';
import 'providers/theme_provider.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'services/supabase_service.dart';
import 'utils/app_theme.dart';

Future<void> _configureOrientationForDevice() async {
  final views = WidgetsBinding.instance.platformDispatcher.views;
  if (views.isEmpty) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    return;
  }

  final view = views.first;
  final devicePixelRatio = view.devicePixelRatio;
  final logicalWidth = view.physicalSize.width / devicePixelRatio;
  final logicalHeight = view.physicalSize.height / devicePixelRatio;

  if (logicalWidth <= 0 || logicalHeight <= 0) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    return;
  }

  final shortestSide = math.min(logicalWidth, logicalHeight);
  final isTablet = shortestSide >= 600;

  await SystemChrome.setPreferredOrientations(
    isTablet
        ? const [
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ]
        : const [
            DeviceOrientation.portraitUp,
            DeviceOrientation.portraitDown,
          ],
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await _configureOrientationForDevice();

  // Initialize services
  await StorageService.init();
  await SupabaseService.init();
  await NotificationService.init();
  await initializeDateFormatting('id_ID', null);

  runApp(const TreeminaSleepApp());
}

class TreeminaSleepApp extends StatelessWidget {
  const TreeminaSleepApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => SleepProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'Treemina Sleep',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            locale: const Locale('id', 'ID'),
            supportedLocales: const [
              Locale('id', 'ID'),
              Locale('en', 'US'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const SplashPage(),
          );
        },
      ),
    );
  }
}
