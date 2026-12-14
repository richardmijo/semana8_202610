import 'package:material_ui/material_ui.dart';

import '../models/note_sort_order.dart';

/// Etiquetas de la interfaz en español por defecto (con opción de cambiar a
/// inglés desde Ajustes para demostrar la persistencia de idioma en Semana 8).
class AppStrings {
  const AppStrings._(this.isSpanish);

  final bool isSpanish;

  static AppStrings of(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return AppStrings._(locale.languageCode != 'en');
  }

  String get appName => 'Reporta Loja';

  // --- Pantalla de bienvenida ---
  String get welcomeTitle =>
      isSpanish ? 'Bienvenido a Reporta Loja' : 'Welcome to Reporta Loja';
  String get welcomeSubtitle => isSpanish
      ? 'Tus notas de campo se guardan localmente con SQLite, y tu tema e idioma sobreviven al cierre con SharedPreferences.'
      : 'Your field notes are stored locally with SQLite, and your theme & language survive app restarts via SharedPreferences.';
  String get welcomeSqlBullet => isSpanish
      ? 'SQLite (sqflite): notas estructuradas con CRUD, whereArgs y migraciones'
      : 'SQLite (sqflite): structured notes with CRUD, whereArgs & migrations';
  String get welcomePrefsBullet => isSpanish
      ? 'Preferencias: tema, idioma y orden de lista sin parpadeo al arrancar'
      : 'Preferences: theme, language & sort order without startup flicker';
  String get welcomeSecureBullet => isSpanish
      ? 'Almacenamiento seguro: token cifrado que se borra al cerrar sesión'
      : 'Secure storage: encrypted session token wiped on sign out';
  String get getStarted => isSpanish ? 'Empezar' : 'Get started';

  // --- Lista de notas ---
  String get myNotes => isSpanish ? 'Mis notas' : 'My notes';
  String get newNote => isSpanish ? 'Nueva nota' : 'New note';
  String get searchHint => isSpanish
      ? "Buscar título o contenido (prueba D'Angelo)..."
      : "Search title or content (try D'Angelo)...";
  String get sortBy => isSpanish ? 'Ordenar por' : 'Sort by';
  String get settings => isSpanish ? 'Ajustes' : 'Settings';
  String get emptyNotesTitle =>
      isSpanish ? 'Aún no tienes notas' : 'You have no notes yet';
  String get emptyNotesSubtitle => isSpanish
      ? 'Toca + para crear una nota o carga notas de ejemplo desde Ajustes.'
      : 'Tap + to create a note or load Loja sample notes from Settings.';
  String get noSearchResults => isSpanish
      ? 'Ninguna nota coincide con tu búsqueda'
      : 'No notes match your search';
  String failedToReadNotes(Object error) => isSpanish
      ? 'No se pudieron leer las notas: $error'
      : 'Could not read notes: $error';
  String get noteDeleted => isSpanish ? 'Nota borrada' : 'Note deleted';
  String get undo => isSpanish ? 'Deshacer' : 'Undo';
  String get markSynced => isSpanish ? 'Sincronizar' : 'Mark synced';
  String get allNotesSynced =>
      isSpanish ? 'Todas las notas sincronizadas' : 'All notes synced';

  String pendingNotesCount(int count) {
    if (isSpanish) {
      return count == 1
          ? '1 nota pendiente de envío'
          : '$count notas pendientes de envío';
    }
    return count == 1 ? '1 note pending sync' : '$count notes pending sync';
  }

  String markedSyncedCount(int count) {
    if (isSpanish) {
      return count == 1
          ? '1 nota marcada como sincronizada'
          : '$count notas marcadas como sincronizadas';
    }
    return count == 1
        ? '1 note marked as synced'
        : '$count notes marked as synced';
  }

  String get loadMoreNotes =>
      isSpanish ? 'Cargar más notas' : 'Load more notes';
  String showingOf(int shown, int total) =>
      isSpanish ? 'Mostrando $shown de $total' : 'Showing $shown of $total';
  String get pendingLabel => isSpanish ? 'Pendiente' : 'Pending';
  String get syncedLabel => isSpanish ? 'Sincronizada' : 'Synced';
  String get noNeighborhood => isSpanish ? 'Sin barrio' : 'No neighborhood';

  String sortOrderLabel(NoteSortOrder order) => switch (order) {
        NoteSortOrder.recent => isSpanish ? 'Más recientes' : 'Most recent',
        NoteSortOrder.oldest => isSpanish ? 'Más antiguas' : 'Oldest first',
        NoteSortOrder.title => isSpanish ? 'Título (A–Z)' : 'Title (A–Z)',
      };

  // --- Editor de notas ---
  String get createNoteTitle => isSpanish ? 'Nueva nota' : 'New note';
  String get editNoteTitle => isSpanish ? 'Editar nota' : 'Edit note';
  String get titleLabel => isSpanish ? 'Título' : 'Title';
  String get titleHint => isSpanish
      ? "Ej.: Reunión con D'Angelo"
      : "e.g., Meeting with D'Angelo";
  String get titleRequired =>
      isSpanish ? 'El título es obligatorio' : 'Title is required';
  String get contentLabel => isSpanish ? 'Contenido' : 'Content';
  String get contentHint => isSpanish
      ? 'Detalles de la nota de campo...'
      : 'Details of the field note...';
  String get neighborhoodLabel =>
      isSpanish ? 'Barrio (migración v2)' : 'Neighborhood (v2 migration)';
  String get save => isSpanish ? 'Guardar' : 'Save';
  String get saving => isSpanish ? 'Guardando...' : 'Saving...';
  String failedToSave(Object error) =>
      isSpanish ? 'No se pudo guardar: $error' : 'Could not save: $error';
  String get noteNoLongerExists =>
      isSpanish ? 'La nota ya no existe' : 'The note no longer exists';
  String get editSyncNotice => isSpanish
      ? 'Al guardar cambios la nota se marca como pendiente de envío (is_synced = 0).'
      : 'Saving changes marks the note as pending sync (is_synced = 0).';

  // --- Ajustes ---
  String get appearanceSection => isSpanish
      ? 'Apariencia (Preferencias)'
      : 'Appearance (Preferences)';
  String get themeLabel => isSpanish ? 'Tema' : 'Theme';
  String get themeSystem => isSpanish ? 'Sistema' : 'System';
  String get themeLight => isSpanish ? 'Claro' : 'Light';
  String get themeDark => isSpanish ? 'Oscuro' : 'Dark';
  String get languageLabel => isSpanish ? 'Idioma' : 'Language';
  String get languageSystem => isSpanish ? 'Por defecto' : 'Default';
  String get languageEs => 'Español';
  String get languageEn => isSpanish ? 'Inglés' : 'English';
  String get labToolsSection => isSpanish
      ? 'Laboratorio de clase (SQLite y preferencias)'
      : 'Class lab tools (SQLite & preferences)';
  String get loadSampleNotes => isSpanish
      ? 'Cargar notas de ejemplo (lote)'
      : 'Load sample Loja notes (batch)';
  String get loadSampleNotesSubtitle => isSpanish
      ? 'Inserta 6 notas en un solo lote, incluida "Reunión con D\'Angelo"'
      : 'Inserts 6 notes in a single batch, including "Reunión con D\'Angelo"';
  String get sampleNotesLoaded => isSpanish
      ? '6 notas de ejemplo insertadas en lote'
      : '6 sample notes inserted using batch';
  String get resetWelcome => isSpanish
      ? 'Volver a mostrar la pantalla de bienvenida'
      : 'Reset welcome screen flag';
  String get resetWelcomeSubtitle => isSpanish
      ? 'Borra la preferencia de bienvenida para probar el primer arranque'
      : 'Removes onboarding flag to test first-launch behavior';
  String get welcomeResetMessage => isSpanish
      ? 'Preferencia reiniciada: cierra y abre la app para ver la bienvenida'
      : 'Welcome flag cleared: restart the app to see it again';
  String get securitySection => isSpanish
      ? 'Sesión y seguridad (Almacenamiento seguro)'
      : 'Session & Security (Secure storage)';
  String get activeSession => isSpanish
      ? 'Sesión activa (token guardado cifrado)'
      : 'Active session (token stored encrypted)';
  String get noActiveSession => isSpanish
      ? 'Sin token de sesión guardado'
      : 'No active session token';
  String get securityNotice => isSpanish
      ? 'Contraseñas y roles NUNCA se guardan en preferencias ni SQLite. Solo el token de sesión va en almacenamiento seguro.'
      : 'Passwords and roles are NEVER saved in preferences or SQLite. Only the session token goes in Secure Storage.';
  String get simulateSignIn => isSpanish
      ? 'Simular inicio de sesión (guardar token)'
      : 'Simulate sign in (save token)';
  String get signOutWipe => isSpanish
      ? 'Cerrar sesión (borrar token + BD local)'
      : 'Sign out (wipe token + local DB)';
  String get confirmSignOutTitle => isSpanish
      ? '¿Cerrar sesión y borrar datos locales?'
      : 'Sign out and clear local data?';
  String get confirmSignOutMessage => isSpanish
      ? 'Siguiendo el principio de supresión (LOPDP), esto borra el token cifrado, la base SQLite (con deleteDatabase) y las preferencias del usuario. El tema e idioma del teléfono se conservan.'
      : 'Following the LOPDP data-erasure principle, this deletes the encrypted token, the SQLite database (via deleteDatabase), and user preferences. Device theme & language are preserved.';
  String get cancel => isSpanish ? 'Cancelar' : 'Cancel';
  String get confirmSignOut => isSpanish ? 'Cerrar sesión' : 'Sign out';
  String get signedInMessage => isSpanish
      ? 'Token de demostración guardado en almacenamiento seguro'
      : 'Demo token saved in secure storage';
  String get signedOutMessage => isSpanish
      ? 'Sesión cerrada: token y notas locales borrados'
      : 'Session closed: token and local notes wiped';
}
