import 'package:material_ui/material_ui.dart';

import '../data/app_preferences.dart';
import '../data/notes_repository.dart';
import '../data/session_manager.dart';
import '../l10n/app_strings.dart';
import '../models/note.dart';
import '../state/preferences_state.dart';

/// Pantalla de configuración, utilidades de laboratorio y cierre de sesión seguro.
///
/// Semana 8 (Tema 2 y Tema 3):
/// - Modifica `themePreference` y `localePreference` directamente (sin FutureBuilder,
///   porque `SharedPreferencesWithCache` ya cargó los valores en `main()`).
/// - Respeta las preferencias del sistema por defecto (`ThemeMode.system` / `null`).
/// - Permite demostrar inserción por lote (`Batch`), reinicio de bienvenida y
///   cierre de sesión real con `FlutterSecureStorage` + `deleteDatabase` (LOPDP).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.preferences,
    required this.repository,
    required this.sessionManager,
  });

  final AppPreferences preferences;
  final NotesRepository repository;
  final SessionManager sessionManager;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Future<bool> _hasSessionFuture;
  bool _dataChanged = false;

  @override
  void initState() {
    super.initState();
    _hasSessionFuture = widget.sessionManager.hasActiveSession();
  }

  void _refreshSessionStatus() {
    setState(
      () => _hasSessionFuture = widget.sessionManager.hasActiveSession(),
    );
  }

  Future<void> _loadSampleNotes() async {
    final now = DateTime.now();
    // Registros de las tarjetas de clase (Sección 2.8 + Ejemplo 2 con apóstrofo).
    final samples = [
      Note(
        title: 'Bache en la 18 de Noviembre',
        content: 'Hueco profundo frente a la esquina; requiere señalización.',
        createdAt: now.subtract(const Duration(hours: 5)),
        neighborhoodId: 1, // San Sebastián
      ),
      Note(
        title: 'Poste sin luz en Jipiro',
        content: 'Luminaria apagada desde hace tres noches cerca del parque.',
        createdAt: now.subtract(const Duration(hours: 4)),
        neighborhoodId: 2, // El Valle
      ),
      Note(
        title: 'Basura acumulada en el mercado',
        content: 'Contenedor lleno en la entrada norte.',
        createdAt: now.subtract(const Duration(hours: 3)),
        neighborhoodId: 1, // San Sebastián
      ),
      Note(
        title: 'Semáforo dañado en la Universitaria',
        content: 'Luz verde intermitente en hora pico.',
        createdAt: now.subtract(const Duration(hours: 2)),
        neighborhoodId: 3, // Sucre
      ),
      Note(
        title: 'Árbol caído en el parque lineal',
        content: 'Obstruye el sendero peatonal tras la lluvia.',
        createdAt: now.subtract(const Duration(hours: 1)),
        neighborhoodId: 4, // Punzara
      ),
      Note(
        title: "Reunión con D'Angelo",
        content:
            'Caso de prueba real para demostrar por qué whereArgs es obligatorio.',
        createdAt: now,
        neighborhoodId: 5, // Zamora Huayco
      ),
    ];

    await widget.repository.insertBatch(samples);
    _dataChanged = true;
    if (!mounted) return;
    final strings = AppStrings.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.sampleNotesLoaded)),
    );
  }

  Future<void> _resetWelcome() async {
    await widget.preferences.resetOnboarding();
    if (!mounted) return;
    final strings = AppStrings.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.welcomeResetMessage)),
    );
  }

  Future<void> _simulateSignIn() async {
    // Solo el token se almacena cifrado. Nunca se guarda la contraseña ni se
    // imprime el token en consola (OWASP MASVS-STORAGE, Tema 3 B.5).
    final demoToken = 'demo_jwt_${DateTime.now().millisecondsSinceEpoch}';
    await widget.sessionManager.saveToken(demoToken);
    if (!mounted) return;
    _refreshSessionStatus();
    final strings = AppStrings.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.signedInMessage)),
    );
  }

  Future<void> _confirmSignOut() async {
    final strings = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.confirmSignOutTitle),
        content: Text(strings.confirmSignOutMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.confirmSignOut),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await widget.sessionManager.signOut(
      database: widget.repository.database,
      preferences: widget.preferences,
    );
    _dataChanged = true;
    if (!mounted) return;
    _refreshSessionStatus();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.signedOutMessage)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_dataChanged);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(strings.settings)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SectionHeading(strings.appearanceSection),
            const SizedBox(height: 8),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: themePreference,
              builder: (context, mode, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.themeLabel,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<ThemeMode>(
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text(strings.themeSystem),
                        icon: const Icon(Icons.brightness_auto),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text(strings.themeLight),
                        icon: const Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text(strings.themeDark),
                        icon: const Icon(Icons.dark_mode_outlined),
                      ),
                    ],
                    selected: {mode},
                    onSelectionChanged: (selection) {
                      themePreference.value = selection.first;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ValueListenableBuilder<Locale?>(
              valueListenable: localePreference,
              builder: (context, currentLocale, _) {
                final selectedCode = currentLocale?.languageCode ?? 'system';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.languageLabel,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: [
                        ButtonSegment(
                          value: 'system',
                          label: Text(strings.languageSystem),
                        ),
                        ButtonSegment(
                          value: 'es',
                          label: Text(strings.languageEs),
                        ),
                        ButtonSegment(
                          value: 'en',
                          label: Text(strings.languageEn),
                        ),
                      ],
                      selected: {selectedCode},
                      onSelectionChanged: (selection) {
                        final chosen = selection.first;
                        localePreference.value =
                            chosen == 'system' ? null : Locale(chosen);
                      },
                    ),
                  ],
                );
              },
            ),
            const Divider(height: 32),
            _SectionHeading(strings.labToolsSection),
            const SizedBox(height: 4),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.playlist_add_rounded),
              title: Text(strings.loadSampleNotes),
              subtitle: Text(strings.loadSampleNotesSubtitle),
              onTap: _loadSampleNotes,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.waving_hand_outlined),
              title: Text(strings.resetWelcome),
              subtitle: Text(strings.resetWelcomeSubtitle),
              onTap: _resetWelcome,
            ),
            const Divider(height: 32),
            _SectionHeading(strings.securitySection),
            const SizedBox(height: 8),
            FutureBuilder<bool>(
              future: _hasSessionFuture,
              builder: (context, snapshot) {
                final isActive = snapshot.data ?? false;
                return Card(
                  elevation: 0,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isActive
                                  ? Icons.verified_user_outlined
                                  : Icons.lock_open_outlined,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isActive
                                    ? strings.activeSession
                                    : strings.noActiveSession,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          strings.securityNotice,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _simulateSignIn,
                              icon: const Icon(Icons.key_outlined),
                              label: Text(strings.simulateSignIn),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: _confirmSignOut,
                              icon: const Icon(Icons.logout_rounded),
                              label: Text(strings.signOutWipe),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
    );
  }
}
