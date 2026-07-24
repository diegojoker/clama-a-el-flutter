import 'dart:io';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme_mode.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../data/services/analytics_service.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../../data/services/notification_service.dart';
import '../../../../data/services/proactive_guide_service.dart';
import '../../../onboarding/presentation/pages/app_gate.dart';
import '../../../saved_verses/presentation/pages/saved_verses_page.dart';
import '../../../widget_store/presentation/pages/widget_store_page.dart';
import '../widgets/settings_row.dart';
import '../widgets/settings_section.dart';
import 'widget_diagnostics_page.dart';

const _kShareActionId = 'share_app_settings';
const _kShareGraciasReward = 10;

/// "Ajustes" tab, ported from `routes/settings.tsx`.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _storage = AppStorageService();
  final _notifications = NotificationService();
  final _proactiveGuide = ProactiveGuideService();
  final _imagePicker = ImagePicker();

  bool _loading = true;
  bool _notificationEnabled = false;
  bool _muralNotificationsEnabled = false;
  String _notificationTime = '08:00';
  BibleTranslation _translation = BibleTranslation.reinaValera1960;
  bool _shareClaimed = false;
  String? _profileImagePath;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _storage.getNotificationEnabled(),
      _storage.getNotificationTime(),
      _storage.getBibleTranslation(),
      _storage.getClaimedGraciasActions(),
      _storage.getProfileImagePath(),
      _storage.getMuralNotificationsEnabled(),
    ]);
    if (!mounted) return;
    setState(() {
      _notificationEnabled = results[0] as bool;
      _notificationTime = results[1] as String;
      _translation = results[2] as BibleTranslation;
      _shareClaimed = (results[3] as Set<String>).contains(_kShareActionId);
      _profileImagePath = results[4] as String?;
      _muralNotificationsEnabled = results[5] as bool;
      _loading = false;
    });
    if (_notificationEnabled) {
      final mood = await _storage.getCurrentMood();
      await _notifications.scheduleDaily(_currentTimeOfDay, mood: mood);
    }
  }

  /// Copies the picked photo into the app's own documents directory under a
  /// fixed filename (overwriting any previous one) so the saved path stays
  /// valid across launches — the picker's own path lives in a cache dir the
  /// OS can clear at any time.
  Future<void> _pickProfileImage() async {
    final picked = await _imagePicker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null || !mounted) return;
    final docsDir = await getApplicationDocumentsDirectory();
    final extension = picked.path.split('.').last;
    final savedFile = await File(picked.path).copy('${docsDir.path}/profile_image.$extension');
    await _storage.setProfileImagePath(savedFile.path);
    if (!mounted) return;
    setState(() => _profileImagePath = savedFile.path);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  TimeOfDay get _currentTimeOfDay {
    final parts = _notificationTime.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() => _notificationEnabled = value);
    await _storage.setNotificationEnabled(value);
    if (value) {
      final mood = await _storage.getCurrentMood();
      await _notifications.scheduleDaily(_currentTimeOfDay, mood: mood);
    } else {
      await _notifications.cancelAll();
    }
  }

  Future<void> _toggleMuralNotifications(bool value) async {
    setState(() => _muralNotificationsEnabled = value);
    await _storage.setMuralNotificationsEnabled(value);
  }

  Future<void> _pickNotificationTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _currentTimeOfDay,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    final formatted = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() => _notificationTime = formatted);
    await _storage.setNotificationTime(formatted);
    if (_notificationEnabled) {
      final mood = await _storage.getCurrentMood();
      await _notifications.scheduleDaily(picked, mood: mood);
    }
  }

  Future<void> _selectTranslation(BibleTranslation t) async {
    setState(() => _translation = t);
    await _storage.setBibleTranslation(t);
  }

  Future<void> _selectTheme(AppThemeMode mode) => ThemeController.instance.setMode(mode);

  void _rateApp() {
    _snack('¡Gracias por tu apoyo! Muy pronto podrás calificarnos en la tienda.');
  }

  Future<void> _shareApp() async {
    await Share.share('Descubre Clama a Él — Clama a mí y te responderé.');
    if (_shareClaimed || !mounted) return;
    final claimed = await _storage.claimGraciasAction(_kShareActionId, _kShareGraciasReward);
    if (!claimed || !mounted) return;
    AnalyticsService().graciasEarned(_kShareActionId);
    setState(() => _shareClaimed = true);
    _snack('¡Gracias! Ganaste $_kShareGraciasReward gracias por compartir.');
  }

  void _openWidgetStore() {
    AnalyticsService().widgetStoreOpened();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WidgetStorePage()));
  }

  void _openWidgetDiagnostics() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WidgetDiagnosticsPage()));
  }

  void _openSavedVerses() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavedVersesPage()));
  }

  Future<void> _debugAddGracias() async {
    final newBalance = await _storage.earnGracias(200);
    if (!mounted) return;
    _snack('+200 gracias (debug). Saldo: $newBalance');
  }

  Future<void> _debugForceAusencia() async {
    final tier = await _proactiveGuide.forceAusencia();
    if (!mounted) return;
    _snack('Gatillo "Ausencia" (tier $tier) disparado — revisa la notificación. Toca de nuevo para el siguiente tier.');
  }

  Future<void> _debugForceMoodNegativo() async {
    await _proactiveGuide.forceMoodNegativo();
    if (!mounted) return;
    _snack('Gatillo "Mood recurrente" disparado — revisa la notificación.');
  }

  Future<void> _debugForceMoodChange() async {
    await _proactiveGuide.forceMoodChange();
    if (!mounted) return;
    _snack('Gatillo "Cambio de mood" disparado — revisa la notificación.');
  }

  Future<void> _confirmResetOnboarding() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Reiniciar onboarding',
          style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.foreground),
        ),
        content: Text(
          'Esto borrará tu nombre, ánimo, tradición y saldo de gracias, y volverá a mostrar la introducción. ¿Continuar?',
          style: AppTextStyles.sans(fontSize: 14, color: AppColors.foreground, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancelar', style: AppTextStyles.sans(fontSize: 14, color: AppColors.mutedForeground)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              'Reiniciar',
              style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _storage.resetOnboarding();
    rootNavigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AppGate()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : ListView(
                key: const Key('settings_page_list'),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
                children: [
                  Text(
                    'PREFERENCIAS',
                    style: AppTextStyles.sans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedForeground,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Ajustes', style: AppTextStyles.serif(fontSize: 30, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 28),

                  SettingsSection(
                    title: 'Foto de perfil',
                    child: Row(
                      children: [
                        CircleAvatar(
                          key: const Key('settings_profile_avatar'),
                          radius: 34,
                          backgroundColor: AppColors.primary,
                          backgroundImage: _profileImagePath != null ? FileImage(File(_profileImagePath!)) : null,
                          child: _profileImagePath == null
                              ? const Icon(Icons.person, color: Colors.white, size: 32)
                              : null,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _pickProfileImage,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.card,
                              foregroundColor: AppColors.foreground,
                              elevation: 0,
                              side: BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: Text(
                              _profileImagePath == null ? 'Elegir foto' : 'Cambiar foto',
                              style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  SettingsSection(
                    title: 'Notificaciones',
                    child: Column(
                      children: [
                        Material(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              value: _notificationEnabled,
                              onChanged: _toggleNotifications,
                              activeThumbColor: AppColors.accent,
                              title: Text(
                                'Recordatorio diario',
                                style: AppTextStyles.sans(fontSize: 14),
                              ),
                            ),
                          ),
                        ),
                        if (_notificationEnabled) ...[
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: _pickNotificationTime,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Hora del recordatorio', style: AppTextStyles.sans(fontSize: 14)),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppColors.border),
                                    ),
                                    child: Text(
                                      _notificationTime,
                                      style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Material(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              value: _muralNotificationsEnabled,
                              onChanged: _toggleMuralNotifications,
                              activeThumbColor: AppColors.accent,
                              title: Text(
                                'Actividad en el Mural',
                                style: AppTextStyles.sans(fontSize: 14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            'Te avisaremos cuando alguien ore por ti o reaccione a tu petición',
                            style: AppTextStyles.sans(fontSize: 11, color: AppColors.mutedForeground),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SettingsSection(
                    title: 'Traducción bíblica',
                    child: Column(
                      children: BibleTranslation.values.map((t) {
                        final selected = _translation == t;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            onTap: () => _selectTranslation(t),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: selected ? AppColors.accent.withValues(alpha: 0.1) : AppColors.card,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: selected ? AppColors.accent : AppColors.border),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(t.label, style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w500)),
                                  if (selected) Icon(Icons.check_circle, size: 18, color: AppColors.accent),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  SettingsSection(
                    title: 'Tema visual',
                    child: ValueListenableBuilder<AppThemeMode>(
                      valueListenable: ThemeController.instance,
                      builder: (context, mode, _) {
                        return Row(
                          children: AppThemeMode.values.map((m) {
                            final selected = mode == m;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(right: m != AppThemeMode.values.last ? 8 : 0),
                                child: InkWell(
                                  onTap: () => _selectTheme(m),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    decoration: BoxDecoration(
                                      color: selected ? AppColors.accent.withValues(alpha: 0.1) : AppColors.card,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: selected ? AppColors.accent : AppColors.border),
                                    ),
                                    child: Column(
                                      children: [
                                        Icon(
                                          switch (m) {
                                            AppThemeMode.light => Icons.wb_sunny_outlined,
                                            AppThemeMode.dark => Icons.nightlight_outlined,
                                            AppThemeMode.sepia => Icons.menu_book_outlined,
                                          },
                                          size: 20,
                                          color: selected ? AppColors.accent : AppColors.foreground,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          m.label,
                                          style: AppTextStyles.sans(
                                            fontSize: 12,
                                            color: selected ? AppColors.accent : AppColors.foreground,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),

                  SettingsSection(
                    title: 'Widgets',
                    child: Column(
                      children: [
                        SettingsRow(
                          icon: Icons.widgets_outlined,
                          title: 'Widget Store',
                          subtitle: 'Personaliza tu pantalla de inicio',
                          showChevron: true,
                          onTap: _openWidgetStore,
                        ),
                        SettingsRow(
                          icon: Icons.bug_report_outlined,
                          title: 'Diagnóstico Widget',
                          subtitle: 'Revisa por qué el widget no carga',
                          showChevron: true,
                          onTap: _openWidgetDiagnostics,
                        ),
                      ],
                    ),
                  ),

                  SettingsSection(
                    title: 'Contenido guardado',
                    child: SettingsRow(
                      icon: Icons.star_outline,
                      title: 'Mis Versículos',
                      subtitle: 'Versículos que has guardado desde Explorar',
                      showChevron: true,
                      onTap: _openSavedVerses,
                    ),
                  ),

                  SettingsSection(
                    title: 'Comunidad',
                    child: Column(
                      children: [
                        SettingsRow(
                          icon: Icons.star_outline,
                          title: 'Valora la app',
                          subtitle: 'Ayúdanos con una reseña',
                          onTap: _rateApp,
                        ),
                        SettingsRow(
                          icon: Icons.ios_share,
                          title: _shareClaimed ? 'Compartido — ¡gracias! ✓' : 'Comparte con amigos',
                          subtitle: _shareClaimed
                              ? 'Ya ganaste tus $_kShareGraciasReward gracias por esto'
                              : 'Lleva la Palabra a más personas (+$_kShareGraciasReward gracias)',
                          onTap: _shareApp,
                        ),
                      ],
                    ),
                  ),

                  // Temporary developer utility — remove once onboarding QA is done.
                  SettingsSection(
                    title: 'Desarrollo',
                    child: Column(
                      children: [
                        SettingsRow(
                          icon: Icons.restart_alt,
                          title: 'Reset onboarding',
                          subtitle: 'Borra el perfil y vuelve a mostrar la introducción',
                          onTap: _confirmResetOnboarding,
                        ),
                        if (kDebugMode) ...[
                          SettingsRow(
                            icon: Icons.bug_report_outlined,
                            title: '+200 gracias (debug)',
                            subtitle: 'Acredita 200 gracias al instante — solo en builds de depuración',
                            onTap: _debugAddGracias,
                          ),
                          SettingsRow(
                            icon: Icons.notifications_active_outlined,
                            title: 'Forzar gatillo: Ausencia',
                            subtitle: 'Cada toque avanza al siguiente tier (1→2→3→4→1...)',
                            onTap: _debugForceAusencia,
                          ),
                          SettingsRow(
                            icon: Icons.notifications_active_outlined,
                            title: 'Forzar gatillo: Mood recurrente',
                            subtitle: 'Dispara la notificación de ánimo negativo recurrente ahora',
                            onTap: _debugForceMoodNegativo,
                          ),
                          SettingsRow(
                            icon: Icons.notifications_active_outlined,
                            title: 'Forzar gatillo: Cambio de mood',
                            subtitle: 'Dispara la notificación de cambio de ánimo ahora',
                            onTap: _debugForceMoodChange,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
