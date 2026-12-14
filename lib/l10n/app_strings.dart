import 'package:material_ui/material_ui.dart';

import '../models/note_sort_order.dart';

/// Textos bilingües (Inglés / Español) de la interfaz.
///
/// Semana 7 + Semana 8 (Tema 2, B.6):
/// Permite demostrar en vivo cómo el cambio de idioma (Sistema / Español /
/// English) actualiza la app al instante y persiste tras cerrar la app gracias
/// a `SharedPreferencesWithCache`.
class AppStrings {
  const AppStrings._(this.isEnglish);

  final bool isEnglish;

  static AppStrings of(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return AppStrings._(locale.languageCode == 'en');
  }

  String get appName => 'Reporta Loja';

  // --- Pantalla de bienvenida ---
  String get welcomeTitle =>
      isEnglish ? 'Welcome to Reporta Loja' : 'Bienvenido a Reporta Loja';
  String get welcomeSubtitle => isEnglish
      ? 'Your field notes are stored locally with SQLite, and your theme & language survive app restarts via SharedPreferences.'
      : 'Tus notas de campo se guardan localmente con SQLite, y tu tema e idioma sobreviven al cierre con SharedPreferences.';
  String get welcomeSqlBullet => isEnglish
      ? 'SQLite (sqflite): structured notes with CRUD, whereArgs & migrations'
      : 'SQLite (sqflite): notas estructuradas con CRUD, whereArgs y migraciones';
  String get welcomePrefsBullet => isEnglish
      ? 'Preferences: theme, language & sort order without startup flicker'
      : 'Preferencias: tema, idioma y orden de lista sin parpadeo al arrancar';
  String get welcomeSecureBullet => isEnglish
      ? 'Secure storage: encrypted session token wiped on sign out'
      : 'Almacenamiento seguro: token cifrado que se borra al cerrar sesión';
  String get getStarted => isEnglish ? 'Get started' : 'Empezar';

  // --- Lista de notas ---
  String get myNotes => isEnglish ? 'My notes' : 'Mis notas';
  String get newNote => isEnglish ? 'New note' : 'Nueva nota';
  String get searchHint => isEnglish
      ? "Search title or content (try D'Angelo)..."
      : "Buscar título o contenido (prueba D'Angelo)...";
  String get sortBy => isEnglish ? 'Sort by' : 'Ordenar por';
  String get settings => isEnglish ? 'Settings' : 'Ajustes';
  String get emptyNotesTitle =>
      isEnglish ? 'You have no notes yet' : 'Aún no tienes notas';
  String get emptyNotesSubtitle => isEnglish
      ? 'Tap + to create a note or load Loja sample notes from Settings.'
      : 'Toca + para crear una nota o carga notas de ejemplo desde Ajustes.';
  String get noSearchResults => isEnglish
      ? 'No notes match your search'
      : 'Ninguna nota coincide con tu búsqueda';
  String failedToReadNotes(Object error) => isEnglish
      ? 'Could not read notes: $error'
      : 'No se pudieron leer las notas: $error';
  String get noteDeleted => isEnglish ? 'Note deleted' : 'Nota borrada';
  String get undo => isEnglish ? 'Undo' : 'Deshacer';
  String get markSynced => isEnglish ? 'Mark synced' : 'Sincronizar';
  String get allNotesSynced =>
      isEnglish ? 'All notes synced' : 'Todas las notas sincronizadas';

  String pendingNotesCount(int count) {
    if (isEnglish) {
      return count == 1 ? '1 note pending sync' : '$count notes pending sync';
    }
    return count == 1
        ? '1 nota pendiente de envío'
        : '$count notas pendientes de envío';
  }

  String markedSyncedCount(int count) {
    if (isEnglish) {
      return count == 1
          ? '1 note marked as synced'
          : '$count notes marked as synced';
    }
    return count == 1
        ? '1 nota marcada como sincronizada'
        : '$count notas marcadas como sincronizadas';
  }

  String get loadMoreNotes =>
      isEnglish ? 'Load more notes' : 'Cargar más notas';
  String showingOf(int shown, int total) =>
      isEnglish ? 'Showing $shown of $total' : 'Mostrando $shown de $total';
  String get pendingLabel => isEnglish ? 'Pending' : 'Pendiente';
  String get syncedLabel => isEnglish ? 'Synced' : 'Sincronizada';
  String get noNeighborhood => isEnglish ? 'No neighborhood' : 'Sin barrio';

  String sortOrderLabel(NoteSortOrder order) => switch (order) {
        NoteSortOrder.recent => isEnglish ? 'Most recent' : 'Más recientes',
        NoteSortOrder.oldest => isEnglish ? 'Oldest first' : 'Más antiguas',
        NoteSortOrder.title => isEnglish ? 'Title (A–Z)' : 'Título (A–Z)',
      };

  // --- Editor de notas ---
  String get createNoteTitle => isEnglish ? 'New note' : 'Nueva nota';
  String get editNoteTitle => isEnglish ? 'Edit note' : 'Editar nota';
  String get titleLabel => isEnglish ? 'Title' : 'Título';
  String get titleHint => isEnglish
      ? "e.g., Meeting with D'Angelo"
      : "Ej.: Reunión con D'Angelo";
  String get titleRequired =>
      isEnglish ? 'Title is required' : 'El título es obligatorio';
  String get contentLabel => isEnglish ? 'Content' : 'Contenido';
  String get contentHint => isEnglish
      ? 'Details of the field note...'
      : 'Detalles de la nota de campo...';
  String get neighborhoodLabel =>
      isEnglish ? 'Neighborhood (v2 migration)' : 'Barrio (migración v2)';
  String get save => isEnglish ? 'Save' : 'Guardar';
  String get saving => isEnglish ? 'Saving...' : 'Guardando...';
  String failedToSave(Object error) =>
      isEnglish ? 'Could not save: $error' : 'No se pudo guardar: $error';
  String get noteNoLongerExists =>
      isEnglish ? 'The note no longer exists' : 'La nota ya no existe';
  String get editSyncNotice => isEnglish
      ? 'Saving changes marks the note as pending sync (is_synced = 0).'
      : 'Al guardar cambios la nota se marca como pendiente de envío (is_synced = 0).';

  // --- Ajustes ---
  String get appearanceSection => isEnglish
      ? 'Appearance (SharedPreferencesWithCache)'
      : 'Apariencia (SharedPreferencesWithCache)';
  String get themeLabel => isEnglish ? 'Theme' : 'Tema';
  String get themeSystem => isEnglish ? 'System' : 'Sistema';
  String get themeLight => isEnglish ? 'Light' : 'Claro';
  String get themeDark => isEnglish ? 'Dark' : 'Oscuro';
  String get languageLabel => isEnglish ? 'Language' : 'Idioma';
  String get languageSystem =>
      isEnglish ? 'Phone language' : 'Idioma del teléfono';
  String get languageEs => 'Español';
  String get languageEn => 'English';
  String get labToolsSection => isEnglish
      ? 'Class lab tools (SQLite & Prefs)'
      : 'Laboratorio de clase (SQLite y Prefs)';
  String get loadSampleNotes => isEnglish
      ? 'Load sample Loja notes (Batch)'
      : 'Cargar notas de ejemplo (Batch)';
  String get loadSampleNotesSubtitle => isEnglish
      ? 'Inserts 6 notes in a single batch, including "Reunión con D\'Angelo"'
      : 'Inserta 6 notas en un solo lote, incluida "Reunión con D\'Angelo"';
  String get sampleNotesLoaded => isEnglish
      ? '6 sample notes inserted using Batch'
      : '6 notas de ejemplo insertadas con Batch';
  String get resetWelcome => isEnglish
      ? 'Reset welcome screen flag'
      : 'Volver a mostrar la pantalla de bienvenida';
  String get resetWelcomeSubtitle => isEnglish
      ? 'Removes onboarding_seen to test first-launch behavior'
      : 'Borra onboarding_seen para probar el arranque limpio';
  String get welcomeResetMessage => isEnglish
      ? 'Welcome flag cleared: restart the app to see it again'
      : 'Preferencia reiniciada: cierra y abre la app para ver la bienvenida';
  String get securitySection => isEnglish
      ? 'Session & Security (FlutterSecureStorage)'
      : 'Sesión y seguridad (FlutterSecureStorage)';
  String get activeSession => isEnglish
      ? 'Active session (token stored encrypted)'
      : 'Sesión activa (token guardado cifrado)';
  String get noActiveSession => isEnglish
      ? 'No active session token'
      : 'Sin token de sesión guardado';
  String get securityNotice => isEnglish
      ? 'Passwords and roles are NEVER saved in preferences or SQLite. Only the session token goes in Secure Storage.'
      : 'Contraseñas y roles NUNCA se guardan en preferencias ni SQLite. Solo el token de sesión va en almacenamiento seguro.';
  String get simulateSignIn => isEnglish
      ? 'Simulate sign in (save token)'
      : 'Simular inicio de sesión (guardar token)';
  String get signOutWipe => isEnglish
      ? 'Sign out (wipe token + local DB)'
      : 'Cerrar sesión (borrar token + BD local)';
  String get confirmSignOutTitle => isEnglish
      ? 'Sign out and clear local data?'
      : '¿Cerrar sesión y borrar datos locales?';
  String get confirmSignOutMessage => isEnglish
      ? 'Following the LOPDP data-erasure principle, this deletes the encrypted token, the SQLite database (via deleteDatabase), and user preferences. Device theme & language are preserved.'
      : 'Siguiendo el principio de supresión (LOPDP), esto borra el token cifrado, la base SQLite (con deleteDatabase) y las preferencias del usuario. El tema e idioma del teléfono se conservan.';
  String get cancel => isEnglish ? 'Cancel' : 'Cancelar';
  String get confirmSignOut => isEnglish ? 'Sign out' : 'Cerrar sesión';
  String get signedInMessage => isEnglish
      ? 'Demo token saved in FlutterSecureStorage'
      : 'Token de demostración guardado en FlutterSecureStorage';
  String get signedOutMessage => isEnglish
      ? 'Session closed: token and local notes wiped'
      : 'Sesión cerrada: token y notas locales borrados';
}
