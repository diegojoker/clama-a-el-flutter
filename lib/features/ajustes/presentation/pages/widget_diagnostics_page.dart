import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/repositories/verse_repository.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../../data/services/home_widget_service.dart';

/// In-app "Can't load widget" diagnostic — reads back whatever the native
/// widget would currently see (no `adb` access needed, for devices that
/// block USB debugging), lets the user force a fresh sync and see each
/// step's raw result, and packages it all into a paste-able report.
class WidgetDiagnosticsPage extends StatefulWidget {
  const WidgetDiagnosticsPage({super.key});

  @override
  State<WidgetDiagnosticsPage> createState() => _WidgetDiagnosticsPageState();
}

class _WidgetDiagnosticsPageState extends State<WidgetDiagnosticsPage> {
  final _storage = AppStorageService();
  final _verseRepository = VerseRepository();
  final _homeWidgetService = HomeWidgetService();

  bool _loading = true;
  bool _syncing = false;
  Map<String, String?> _currentData = const {};
  WidgetSyncResult? _lastSyncResult;
  String? _syncError;

  @override
  void initState() {
    super.initState();
    _loadCurrentData();
  }

  Future<void> _loadCurrentData() async {
    setState(() => _loading = true);
    final data = await _homeWidgetService.readCurrentData();
    if (!mounted) return;
    setState(() {
      _currentData = data;
      _loading = false;
    });
  }

  Future<void> _syncNow() async {
    setState(() {
      _syncing = true;
      _syncError = null;
    });
    try {
      final mood = await _storage.getCurrentMood();
      final verse = await _verseRepository.getVerseForMood(mood);
      final themeId = await _storage.getWidgetTheme();
      final tempExpiry = await _storage.getTempUnlockExpiry(themeId);
      final result = await _homeWidgetService.syncAll(verse: verse, themeId: themeId, tempUnlockExpiresAt: tempExpiry);
      final freshData = await _homeWidgetService.readCurrentData();
      if (!mounted) return;
      setState(() {
        _lastSyncResult = result;
        _currentData = freshData;
        _syncing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _syncError = e.toString();
        _syncing = false;
      });
    }
  }

  String _buildDiagnosticText() {
    final buffer = StringBuffer()
      ..writeln('=== Diagnóstico Widget — Clama a Él ===')
      ..writeln('Fecha: ${DateTime.now().toIso8601String()}')
      ..writeln('Plataforma: ${Platform.operatingSystem} ${Platform.operatingSystemVersion}')
      ..writeln()
      ..writeln('--- Valores actuales guardados ---')
      ..writeln('verse_text: ${_currentData['verse_text'] ?? '(null)'}')
      ..writeln('verse_reference: ${_currentData['verse_reference'] ?? '(null)'}')
      ..writeln('widget_theme: ${_currentData['widget_theme'] ?? '(null)'}')
      ..writeln()
      ..writeln('--- Última sincronización ---');
    final result = _lastSyncResult;
    if (result == null) {
      buffer.writeln('(todavía no ejecutada en esta sesión)');
    } else {
      buffer
        ..writeln('Hora: ${result.at.toIso8601String()}')
        ..writeln('verse_text guardado: ${result.verseTextSaved}')
        ..writeln('verse_reference guardado: ${result.verseReferenceSaved}')
        ..writeln('widget_theme guardado: ${result.widgetThemeSaved}');
      for (final entry in result.updateResults.entries) {
        buffer.writeln('updateWidget(${entry.key}): ${entry.value}');
      }
    }
    if (_syncError != null) {
      buffer
        ..writeln()
        ..writeln('--- Error en la última sincronización ---')
        ..writeln(_syncError);
    }
    return buffer.toString();
  }

  Future<void> _copyDiagnostics() async {
    await Clipboard.setData(ClipboardData(text: _buildDiagnosticText()));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Diagnóstico copiado al portapapeles')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back, color: AppColors.foreground),
                  ),
                  Text('Diagnóstico Widget', style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                      children: [
                        const _SectionTitle('Valores actuales guardados'),
                        _DiagnosticRow(label: 'verse_text', value: _currentData['verse_text']),
                        _DiagnosticRow(label: 'verse_reference', value: _currentData['verse_reference']),
                        _DiagnosticRow(label: 'widget_theme', value: _currentData['widget_theme']),
                        const SizedBox(height: 24),
                        const _SectionTitle('Última sincronización'),
                        if (_lastSyncResult == null)
                          Text(
                            'Todavía no ejecutada — toca "Sincronizar widget ahora"',
                            style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
                          )
                        else ...[
                          _DiagnosticRow(label: 'verse_text guardado', value: '${_lastSyncResult!.verseTextSaved}'),
                          _DiagnosticRow(
                            label: 'verse_reference guardado',
                            value: '${_lastSyncResult!.verseReferenceSaved}',
                          ),
                          _DiagnosticRow(label: 'widget_theme guardado', value: '${_lastSyncResult!.widgetThemeSaved}'),
                          const SizedBox(height: 8),
                          Text(
                            'updateWidget por tamaño:',
                            style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          for (final entry in _lastSyncResult!.updateResults.entries)
                            _DiagnosticRow(label: entry.key, value: '${entry.value}'),
                        ],
                        if (_syncError != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(_syncError!, style: AppTextStyles.sans(fontSize: 12, color: Colors.red)),
                          ),
                        ],
                        const SizedBox(height: 28),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            key: const Key('widget_diagnostics_sync_button'),
                            onPressed: _syncing ? null : _syncNow,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            child: _syncing
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : Text(
                                    'Sincronizar widget ahora',
                                    style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton(
                            key: const Key('widget_diagnostics_copy_button'),
                            onPressed: _copyDiagnostics,
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            child: Text(
                              'Copiar diagnóstico',
                              style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.foreground),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title.toUpperCase(),
        style: AppTextStyles.sans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.mutedForeground,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}

class _DiagnosticRow extends StatelessWidget {
  final String label;
  final String? value;

  const _DiagnosticRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.sans(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.mutedForeground)),
          const SizedBox(height: 2),
          Text(
            value ?? '(null)',
            style: AppTextStyles.sans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: value == null ? Colors.red : AppColors.foreground,
            ),
          ),
        ],
      ),
    );
  }
}
