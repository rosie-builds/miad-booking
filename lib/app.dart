import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart' hide Provider;

import 'data/booking_repository.dart';
import 'services/reminders.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'ui/screens/shell.dart';
import 'ui/screens/splash_screen.dart';

class MiadApp extends StatelessWidget {
  const MiadApp({
    super.key,
    required this.repo,
    this.reminders,
    this.showSplash = true,
  });

  final BookingRepository repo;
  final ReminderService? reminders;
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AppState(repo, reminders: reminders)..load(),
        ),
      ],
      child: MaterialApp(
        title: 'ميعاد',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: showSplash ? const SplashScreen() : const Shell(),
      ),
    );
  }
}
