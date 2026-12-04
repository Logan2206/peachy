import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_shell.dart';
import 'services/claude_service.dart';
import 'screens/welcome_screen.dart';
import 'state/app_state.dart';
import 'state/exercise_library.dart';
import 'theme/peach_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'fr_FR';
  await initializeDateFormatting('fr_FR');
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark),
  );
  final prefs = await SharedPreferences.getInstance();
  final library = ExerciseLibrary(prefs: prefs);
  final state = AppState(prefs: prefs, library: library);
  library.loadPack();
  state.notifications.init().then((_) => state.rescheduleReminders()).catchError((_) {});
  runApp(PeachyApp(state: state));
}

class PeachyApp extends StatelessWidget {
  PeachyApp({super.key, required this.state, ClaudeKeyStore? keys, ExerciseAI? ai})
    : keys = keys ?? ClaudeKeyStore(),
      ai = ai ?? ExerciseAI();
  final AppState state;
  final ClaudeKeyStore keys;
  final ExerciseAI ai;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: state),
      ChangeNotifierProvider.value(value: state.library),
      Provider.value(value: keys),
      Provider.value(value: ai),
    ],
    child: MaterialApp(
      title: 'Peachy',
      debugShowCheckedModeBanner: false,
      theme: buildPeachTheme(),
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const _Root(),
    ),
  );
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final onboarded = context.select<AppState, bool>((s) => s.profile.onboarded);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      child: onboarded ? const HomeShell() : const WelcomeScreen(),
    );
  }
}
