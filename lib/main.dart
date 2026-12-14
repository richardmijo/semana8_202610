import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'data/app_preferences.dart';
import 'data/notes_repository.dart';
import 'data/session_manager.dart';
import 'screens/notes_screen.dart';
import 'screens/welcome_screen.dart';
import 'state/preferences_state.dart';

/// Punto de entrada de la aplicación (Semana 8: SQLite + SharedPreferences).
///
/// Tres puntos clave de este `main()` (Tema 2, B.6):
/// 1. `WidgetsFlutterBinding.ensureInitialized()` es obligatorio antes de usar
///    plugins nativos (`shared_preferences`, `sqflite`) previo a `runApp()`.
/// 2. Cargamos `preferences` ANTES de `runApp()` para que el primer cuadro ya
///    se dibuje con el tema e idioma guardados, evitando parpadeo visual.
/// 3. Conectamos los `ValueNotifier` de las semanas 6 y 7 para que cada cambio
///    se persista automáticamente en disco.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final preferences = await AppPreferences.create();

  // 1. Leer preferencias al arrancar (antes del primer cuadro).
  themePreference.value = preferences.themeMode;
  localePreference.value = preferences.locale;

  // 2. Guardar automáticamente cada cambio de tema o idioma.
  themePreference.addListener(
    () => preferences.saveThemeMode(themePreference.value),
  );
  localePreference.addListener(
    () => preferences.saveLocale(localePreference.value),
  );

  runApp(
    ReportaLojaApp(
      preferences: preferences,
      repository: NotesRepository(),
      sessionManager: SessionManager(),
    ),
  );
}

class ReportaLojaApp extends StatelessWidget {
  const ReportaLojaApp({
    super.key,
    required this.preferences,
    required this.repository,
    required this.sessionManager,
  });

  final AppPreferences preferences;
  final NotesRepository repository;
  final SessionManager sessionManager;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([themePreference, localePreference]),
      builder: (context, _) {
        return MaterialApp(
          title: 'Reporta Loja · Week 8',
          debugShowCheckedModeBanner: false,
          themeMode: themePreference.value,
          locale: localePreference.value,
          supportedLocales: const [
            Locale('es'),
            Locale('en'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF005B96),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF005B96),
              brightness: Brightness.dark,
            ),
          ),
          home: preferences.onboardingSeen
              ? NotesScreen(
                  preferences: preferences,
                  repository: repository,
                  sessionManager: sessionManager,
                )
              : WelcomeScreen(
                  preferences: preferences,
                  repository: repository,
                  sessionManager: sessionManager,
                ),
        );
      },
    );
  }
}
