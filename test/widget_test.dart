import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:semana8_202610/data/app_preferences.dart';
import 'package:semana8_202610/data/local_database.dart';
import 'package:semana8_202610/data/notes_repository.dart';
import 'package:semana8_202610/data/session_manager.dart';
import 'package:semana8_202610/main.dart';
import 'package:semana8_202610/state/preferences_state.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'preferences_and_session_test.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    // `databaseFactoryFfiNoIsolate` evita el desfase entre el reloj simulado
    // (`FakeAsync`) de `testWidgets` y el isolate en segundo plano de FFI.
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  testWidgets(
      "End-to-end flow: onboarding -> create D'Angelo note -> verify list",
      (WidgetTester tester) async {
    themePreference.value = ThemeMode.light;
    // Con `null` (valor por defecto), todos los labels deben mostrarse en español.
    localePreference.value = null;

    final preferences = AppPreferences.forTesting(InMemoryKeyValueStore());
    final database = LocalDatabase.forTesting(path: inMemoryDatabasePath);
    final repository = NotesRepository(database: database);
    final sessionManager = SessionManager(secureStore: InMemorySecureStore());

    await tester.pumpWidget(
      ReportaLojaApp(
        preferences: preferences,
        repository: repository,
        sessionManager: sessionManager,
      ),
    );
    await tester.pumpAndSettle();

    // 1. Primera apertura: aparece la pantalla de bienvenida en español
    expect(find.text('Bienvenido a Reporta Loja'), findsOneWidget);

    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();

    // 2. Navega a la lista de notas (vacía inicialmente) y marca onboardingSeen
    expect(find.text('Mis notas'), findsOneWidget);
    expect(find.text('Aún no tienes notas'), findsOneWidget);
    expect(preferences.onboardingSeen, isTrue);

    // 3. Crea una nota con apóstrofo desde el editor
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      "Reunión con D'Angelo",
    );
    await tester.enterText(
      find.byType(TextFormField).last,
      'Validar búsqueda segura con whereArgs',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    // 4. La nota aparece en la lista y se contabiliza como pendiente de envío
    expect(find.text("Reunión con D'Angelo"), findsOneWidget);
    expect(find.text('1 nota pendiente de envío'), findsOneWidget);

    await database.close();
  });
}
