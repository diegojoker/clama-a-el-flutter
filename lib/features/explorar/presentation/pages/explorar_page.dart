import 'package:flutter/material.dart';
import '../../../../core/constants/bible_stories.dart';
import '../../../../core/constants/explorar_temas.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/verse.dart';
import '../../../../data/repositories/verse_repository.dart';
import '../../../../data/services/analytics_service.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../../shared/widgets/verse_share_sheet.dart';
import 'story_detail_page.dart';
import 'tema_verses_page.dart';

const kIaSearchGraciasCost = 2;

/// "Explorar" tab: AI-search card (simulated locally, no backend), temas
/// grid and Historias Bíblicas carousel, ported from `routes/explorar.tsx`.
class ExplorarPage extends StatefulWidget {
  const ExplorarPage({super.key});

  @override
  State<ExplorarPage> createState() => _ExplorarPageState();
}

class _ExplorarPageState extends State<ExplorarPage> {
  final _verseRepository = VerseRepository();
  final _storage = AppStorageService();

  final _searchController = TextEditingController();
  bool _searching = false;
  List<Verse>? _searchResults;
  final Set<String> _savedVerseRefs = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleIaSearch() async {
    final query = _searchController.text.trim();
    if (query.length < 5) {
      _snack('Describe tu situación con más detalle');
      return;
    }

    final balance = await _storage.getGraciasBalance();
    if (balance < kIaSearchGraciasCost) {
      _snack('No tienes suficientes gracias para la búsqueda');
      return;
    }

    setState(() => _searching = true);
    await Future.delayed(const Duration(seconds: 2));

    await _storage.spendGracias(kIaSearchGraciasCost);
    AnalyticsService().graciasSpent('explorar_ia_search');
    final results = await _verseRepository.getRandomSample(3);
    if (!mounted) return;
    setState(() {
      _searchResults = results;
      _searching = false;
    });
  }

  Future<void> _shareVerse(Verse verse) async {
    await showVerseShareOptions(context, verse);
  }

  Future<void> _saveVerse(Verse verse) async {
    final saved = await _storage.saveVerse(verse);
    if (!mounted) return;
    setState(() => _savedVerseRefs.add(verse.reference));
    _snack(saved ? 'Versículo guardado' : 'Ya habías guardado este versículo');
  }

  void _openTema(ExplorarTema tema) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TemaVersesPage(tema: tema)),
    );
  }

  void _openStory(BibleStory story) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => StoryDetailPage(story: story)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          key: const Key('explorar_page_list'),
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Explorar', style: AppTextStyles.serif(fontSize: 28, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    'Clama a mí y te responderé. — Jeremías 33:3',
                    style: AppTextStyles.sans(
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Encuentra el versículo perfecto para ti',
                      style: AppTextStyles.serif(fontSize: 17, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Describe lo que estás viviendo y la IA encontrará las palabras exactas que necesitas.',
                      style: AppTextStyles.sans(fontSize: 13, color: Colors.white.withValues(alpha: 0.8), height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _searchController,
                      minLines: 3,
                      maxLines: 5,
                      style: AppTextStyles.sans(fontSize: 14, color: Colors.white),
                      cursorColor: Colors.white,
                      decoration: InputDecoration(
                        hintText: 'Describe cómo te sientes o qué estás pasando...',
                        hintStyle: AppTextStyles.sans(fontSize: 14, color: Colors.white.withValues(alpha: 0.4)),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.1),
                        contentPadding: const EdgeInsets.all(14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _searching ? null : _handleIaSearch,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: AppColors.foreground,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: _searching
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.foreground),
                                  ),
                                  const SizedBox(width: 10),
                                  Text('Buscando sabiduría...', style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w700)),
                                ],
                              )
                            : Text(
                                'Buscar — $kIaSearchGraciasCost gracias ✨',
                                style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w700),
                              ),
                      ),
                    ),
                    if (_searchResults != null) ...[
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome, size: 14, color: AppColors.accent),
                          const SizedBox(width: 6),
                          Text(
                            'RESULTADOS PARA TI',
                            style: AppTextStyles.sans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (final verse in _searchResults!) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InkWell(
                                onTap: () => _openTema(kExplorarTemas.firstWhere(
                                  (t) => verse.temas.contains(t.id),
                                  orElse: () => kExplorarTemas.first,
                                )),
                                borderRadius: BorderRadius.circular(8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      verse.reference,
                                      style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.accent),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '"${verse.text}"',
                                      style: AppTextStyles.serif(fontSize: 15, fontStyle: FontStyle.italic, color: Colors.white),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Este versículo te recuerda que Dios tiene el control y te ofrece paz en momentos difíciles.',
                                      style: AppTextStyles.sans(fontSize: 11, color: Colors.white.withValues(alpha: 0.6)),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _VerseActionButton(
                                      icon: Icons.share_outlined,
                                      label: 'Compartir',
                                      onTap: () => _shareVerse(verse),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _VerseActionButton(
                                      icon: _savedVerseRefs.contains(verse.reference) ? Icons.star : Icons.star_border,
                                      label: 'Guardar',
                                      onTap: () => _saveVerse(verse),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                      Center(
                        child: TextButton(
                          onPressed: () => setState(() => _searchResults = null),
                          child: Text(
                            'Limpiar resultados',
                            style: AppTextStyles.sans(fontSize: 12, color: Colors.white.withValues(alpha: 0.6)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
              child: Center(
                child: Text(
                  'IMPULSADO POR IA',
                  style: AppTextStyles.sans(
                    fontSize: 10,
                    color: AppColors.mutedForeground,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: InkWell(
                onTap: () => _snack('Devocionales — próximamente'),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text('Nuevo', style: AppTextStyles.sans(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
                          ),
                          const Icon(Icons.local_fire_department, color: AppColors.accent, size: 22),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text('Devocionales Diarios', style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
                      const SizedBox(height: 2),
                      Text(
                        'Alimento espiritual para cada momento de tu vida.',
                        style: AppTextStyles.sans(fontSize: 12, color: Colors.white.withValues(alpha: 0.8)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
              child: Text('Versículos por tema', style: AppTextStyles.sans(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.7,
                children: kExplorarTemas.map((tema) {
                  return InkWell(
                    onTap: () => _openTema(tema),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: tema.gradient,
                        ),
                      ),
                      padding: const EdgeInsets.all(12),
                      alignment: Alignment.bottomLeft,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            tema.label,
                            style: AppTextStyles.serif(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white),
                          ),
                          Text(tema.emoji, style: const TextStyle(fontSize: 15)),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
              child: Text('Historias Bíblicas', style: AppTextStyles.sans(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 176,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: kBibleStories.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final story = kBibleStories[i];
                  return InkWell(
                    onTap: () => _openStory(story),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 140,
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 80,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: story.gradient,
                              ),
                            ),
                            child: const Icon(Icons.menu_book_outlined, color: Colors.white70, size: 28),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  story.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  story.reference.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.sans(fontSize: 9, color: AppColors.mutedForeground, letterSpacing: 0.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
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

/// Small ghost-style action button for the AI search result cards
/// (Compartir / Guardar), styled for the translucent card over the primary
/// background.
class _VerseActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _VerseActionButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: AppColors.accent),
              const SizedBox(width: 6),
              Text(label, style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}
