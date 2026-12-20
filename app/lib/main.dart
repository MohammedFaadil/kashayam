import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme.dart';
import 'data/store.dart';
import 'screens/onboarding.dart';
import 'services/notifications.dart';

final navigatorKey = GlobalKey<NavigatorState>();

const kLightScreenBars = SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark, statusBarBrightness: Brightness.light, systemNavigationBarColor: Colors.transparent, systemNavigationBarIconBrightness: Brightness.dark);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(kLightScreenBars);
  final state = AppState(PhoneStorage());
  await state.load();
  await Notifications.instance.init();
  state.rescheduleReminders();
  runApp(KashayamApp(state: state));
}

class KashayamApp extends StatelessWidget {
  const KashayamApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
        state: state,
        child: MaterialApp(
          title: 'Kashayam',
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
          theme: buildTheme(),
          // Large accessibility text still works, but is capped so layouts stay intact.
          // Dark status-bar icons on every light screen; the green splash overrides this while it shows.
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(value: kLightScreenBars, child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: child!)),
          home: const SplashScreen(),
        ),
      );
}
