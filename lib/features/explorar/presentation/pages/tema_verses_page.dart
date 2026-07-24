import 'package:flutter/material.dart';
import '../../../../core/constants/explorar_temas.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/verse.dart';
import '../../../../data/repositories/verse_repository.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../../shared/widgets/verse_share_sheet.dart';

/// Verses filtered by a single tema, ported from the `selectedTema` detail
/// view in `routes/explorar.tsx`.
class TemaVersesPage extends StatefulWidget {
  final ExplorarTema tema;

  const TemaVersesPage({super.key, required this.tema});

  @override
  State<TemaVersesPage> createState() => _TemaVersesPageState();
}

class _TemaVersesPageState extends State<TemaVersesPage> {
  final _repo = VerseRepository();
  final _storage = AppStorageService();
  bool _loading = true;
  List<Verse> _verses = [];
  final Set<String> _savedVerseRefs = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final verses = await _repo.getVersesByTema(widget.tema.id);
    if (!mounted) return;
    setState(() {
      _verses = verses;
      _loading = false;
    });
  }

  Future<void> _shareVerse(Verse verse) async {
    await showVerseShareOptions(context, verse);
  }

  Future<void> _saveVerse(Verse verse) async {
    final saved = await _storage.saveVerse(verse);
    if (!mounted) return;
    setState(() => _savedVerseRefs.add(verse.reference));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(saved ? 'Versículo guardado' : 'Ya habías guardado este versículo')));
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
                  Text(
                    '${widget.tema.emoji} ${widget.tema.label}',
                    style: AppTextStyles.serif(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : _verses.isEmpty
                      ? Center(
                          child: Text(
                            'Próximamente más versículos sobre este tema.',
                            style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
                          ),
                        )
                      : ListView.builder(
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
                                      const SizedBox(width: 20),
                                      TextButton.icon(
                                        onPressed: () => _saveVerse(verse),
                                        icon: Icon(
                                          _savedVerseRefs.contains(verse.reference) ? Icons.star : Icons.star_border,
                                          size: 16,
                                          color: AppColors.accent,
                                        ),
                                        label: Text(
                                          'Guardar',
                                          style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.accent),
                                        ),
                                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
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
