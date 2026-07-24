import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/verse.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../../shared/widgets/verse_share_sheet.dart';

/// "Mis Versículos": verses saved from Explorar (AI search results and tema
/// lists) via `AppStorageService.saveVerse` (`vdd:saved_verses`). Reachable
/// from Ajustes and from a Diario entry point.
class SavedVersesPage extends StatefulWidget {
  const SavedVersesPage({super.key});

  @override
  State<SavedVersesPage> createState() => _SavedVersesPageState();
}

class _SavedVersesPageState extends State<SavedVersesPage> {
  final _storage = AppStorageService();
  bool _loading = true;
  List<Verse> _verses = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final verses = await _storage.getSavedVerses();
    if (!mounted) return;
    setState(() {
      _verses = verses;
      _loading = false;
    });
  }

  Future<void> _shareVerse(Verse verse) async {
    await showVerseShareOptions(context, verse);
  }

  Future<void> _removeVerse(Verse verse) async {
    await _storage.removeSavedVerse(verse.reference);
    if (!mounted) return;
    setState(() => _verses.removeWhere((v) => v.reference == verse.reference));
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
                  Text('Mis Versículos', style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : _verses.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.only(top: 120),
                          children: [
                            const Center(child: Icon(Icons.star_border, size: 40, color: AppColors.accent)),
                            const SizedBox(height: 16),
                            Center(
                              child: Text(
                                'Aún no has guardado versículos',
                                style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 40),
                                child: Text(
                                  'Toca "Guardar" en cualquier versículo de Explorar para verlo aquí',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          key: const Key('saved_verses_list'),
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                          itemCount: _verses.length,
                          itemBuilder: (context, i) {
                            final verse = _verses[i];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    verse.reference.toUpperCase(),
                                    style: AppTextStyles.sans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.accent,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '"${verse.text}"',
                                    style: AppTextStyles.serif(fontSize: 17, fontStyle: FontStyle.italic, height: 1.4),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => _shareVerse(verse),
                                        icon: const Icon(Icons.share_outlined, size: 16, color: AppColors.accent),
                                        label: Text(
                                          'Compartir',
                                          style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.accent),
                                        ),
                                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        onPressed: () => _removeVerse(verse),
                                        icon: Icon(Icons.delete_outline, size: 18, color: AppColors.mutedForeground),
                                        tooltip: 'Quitar de guardados',
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
