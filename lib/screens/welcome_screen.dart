import 'package:material_ui/material_ui.dart';

import '../data/app_preferences.dart';
import '../data/notes_repository.dart';
import '../data/session_manager.dart';
import '../l10n/app_strings.dart';
import 'notes_screen.dart';

/// Pantalla de bienvenida que solo aparece la primera vez que se abre la app.
///
/// Semana 8 (Tema 2, B.7):
/// Persiste la bandera booleana `onboarding_seen` y navega con `pushReplacement`
/// para que el botón "Atrás" no vuelva a esta pantalla.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.preferences,
    required this.repository,
    required this.sessionManager,
  });

  final AppPreferences preferences;
  final NotesRepository repository;
  final SessionManager sessionManager;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _isSubmitting = false;

  Future<void> _continue() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    await widget.preferences.markOnboardingSeen();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => NotesScreen(
          preferences: widget.preferences,
          repository: widget.repository,
          sessionManager: widget.sessionManager,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(
                Icons.storage_rounded,
                size: 72,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 20),
              Text(
                strings.welcomeTitle,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                strings.welcomeSubtitle,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              _PillarCard(
                icon: Icons.table_chart_outlined,
                text: strings.welcomeSqlBullet,
              ),
              const SizedBox(height: 12),
              _PillarCard(
                icon: Icons.tune_rounded,
                text: strings.welcomePrefsBullet,
              ),
              const SizedBox(height: 12),
              _PillarCard(
                icon: Icons.lock_outline_rounded,
                text: strings.welcomeSecureBullet,
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _isSubmitting ? null : _continue,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(strings.getStarted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillarCard extends StatelessWidget {
  const _PillarCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }
}
