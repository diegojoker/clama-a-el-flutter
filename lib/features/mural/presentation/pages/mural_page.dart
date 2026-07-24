import 'package:flutter/material.dart';
import '../../../../core/constants/mural_categories.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/mural_post.dart';
import '../../../../data/repositories/mural_repository.dart';
import '../../../../data/services/analytics_service.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../../data/services/prayer_generation_service.dart';
import '../../../../shared/widgets/ad_banner_widget.dart';
import '../widgets/new_petition_sheet.dart';
import '../widgets/prayer_card.dart';

/// "Mural de Oración" tab: a feed of prayer petitions, ported from the
/// product spec (reactions, "Orar por esta persona" gracias reward,
/// category filters, Más recientes/Más orados sort, new-petition modal).
/// Persisted under `vdd:mural_posts` via [MuralRepository].
class MuralPage extends StatefulWidget {
  const MuralPage({super.key});

  @override
  State<MuralPage> createState() => _MuralPageState();
}

class _MuralPageState extends State<MuralPage> {
  final _repo = MuralRepository();
  final _storage = AppStorageService();
  final _prayerGenerator = PrayerGenerationService();

  bool _loading = true;
  List<MuralPost> _posts = [];
  Set<String> _reactedKeys = {};
  Set<String> _prayedIds = {};
  int _balance = 0;
  String? _categoryFilter;
  bool _sortByMostPrayed = false;
  String? _generatingPrayerForId;
  String? _profileImagePath;
  String _userName = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _repo.getPosts(),
      _repo.getReactedKeys(),
      _repo.getPrayedPostIds(),
      _storage.getGraciasBalance(),
      _storage.getProfileImagePath(),
      _storage.getUserName(),
    ]);
    if (!mounted) return;
    setState(() {
      _posts = results[0] as List<MuralPost>;
      _reactedKeys = results[1] as Set<String>;
      _prayedIds = results[2] as Set<String>;
      _balance = results[3] as int;
      _profileImagePath = results[4] as String?;
      _userName = results[5] as String;
      _loading = false;
    });
  }

  /// The current user's own photo only applies to posts they themselves
  /// authored under their real name — never to anonymous or other authors'
  /// posts (including the seeded demo ones), which this app has no photo
  /// data for.
  String? _avatarFor(MuralPost post) {
    if (post.anonymous || _profileImagePath == null) return null;
    return post.authorName == _userName ? _profileImagePath : null;
  }

  /// Same identification the photo uses (non-anonymous posts authored under
  /// the current `vdd:user_name`) — reacting to or praying for your own
  /// petition doesn't make sense, so [PrayerCard] disables those actions
  /// when this is true. Anonymous posts are never flagged as "own", mirroring
  /// [_avatarFor]'s existing anonymity handling.
  bool _isOwnPost(MuralPost post) => !post.anonymous && _userName.isNotEmpty && post.authorName == _userName;

  List<MuralPost> get _visiblePosts {
    var list = _categoryFilter == null
        ? _posts
        : _posts.where((p) => p.category == _categoryFilter).toList();
    list = [...list];
    if (_sortByMostPrayed) {
      list.sort((a, b) => b.prayCount.compareTo(a.prayCount));
    } else {
      list.sort((a, b) => b.date.compareTo(a.date));
    }
    return list;
  }

  Future<void> _handleReact(String postId, String emoji) async {
    MuralPost? post;
    for (final p in _posts) {
      if (p.id == postId) {
        post = p;
        break;
      }
    }
    if (post == null || _isOwnPost(post)) return;
    final ok = await _repo.react(postId, emoji);
    if (!ok || !mounted) return;
    await _load();
  }

  Future<void> _handlePray(String postId) async {
    if (_generatingPrayerForId != null) return;
    MuralPost? post;
    for (final p in _posts) {
      if (p.id == postId) {
        post = p;
        break;
      }
    }
    if (post == null || _isOwnPost(post)) return;

    setState(() => _generatingPrayerForId = postId);
    final generated = await _prayerGenerator.generate(petitionText: post.content, category: post.category);
    if (!mounted) return;
    setState(() => _generatingPrayerForId = null);

    final confirmed = await _showPrayerDialog(generated);
    if (confirmed != true || !mounted) return;

    final ok = await _repo.prayFor(postId);
    if (!ok) return;
    await _storage.earnGracias(1);
    AnalyticsService().prayerSent();
    AnalyticsService().graciasEarned('prayer');
    if (!mounted) return;
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('¡Gracias! Ganaste 1 gracia por orar 🙏')));
  }

  Future<bool?> _showPrayerDialog(GeneratedPrayer prayer) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Tu oración',
          style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.foreground),
        ),
        content: Text(
          prayer.text,
          style: AppTextStyles.sans(fontSize: 14, color: AppColors.foreground, height: 1.5),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                'Amén 🙏',
                style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openNewPetition() async {
    final result = await showNewPetitionSheet(context);
    if (result == null || !mounted) return;

    final mood = await _storage.getCurrentMood();
    final name = result.anonymous ? null : await _storage.getUserName();

    await _repo.addPost(MuralPost(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: DateTime.now(),
      anonymous: result.anonymous,
      authorName: name,
      category: result.category,
      mood: mood,
      content: result.content,
    ));
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: Padding(
        // The FAB floats relative to the whole Scaffold, not the body's
        // Column — without this, it would sit on top of the AdBannerWidget
        // reserved at the bottom instead of above it. Hardcoded rather than
        // subscription-aware: there's no subscriber today (no payment
        // system yet), so the banner is always present; once subscriptions
        // ship, this should collapse to zero alongside the banner itself.
        padding: const EdgeInsets.only(bottom: kAdBannerHeight),
        child: FloatingActionButton.extended(
          key: const Key('mural_new_petition_fab'),
          onPressed: _openNewPetition,
          backgroundColor: const Color(0xFFC9A84C),
          foregroundColor: Colors.white,
          icon: const Text('🙏', style: TextStyle(fontSize: 18)),
          label: Text(
            'Pedir oración',
            style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 20, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Mural de Oración',
                            style: AppTextStyles.serif(fontSize: 20, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Icon(Icons.star, size: 14, color: AppColors.accent),
                        const SizedBox(width: 3),
                        Text(
                          '$_balance',
                          style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.accent),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      children: [
                        _CategoryChip(
                          label: 'Todas',
                          icon: Icons.apps,
                          active: _categoryFilter == null,
                          onTap: () => setState(() => _categoryFilter = null),
                        ),
                        const SizedBox(width: 8),
                        for (final cat in kMuralCategories) ...[
                          _CategoryChip(
                            label: cat.label,
                            icon: cat.icon,
                            active: _categoryFilter == cat.label,
                            onTap: () => setState(() => _categoryFilter = cat.label),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SortSegment(
                            label: 'Más recientes',
                            active: !_sortByMostPrayed,
                            onTap: () => setState(() => _sortByMostPrayed = false),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SortSegment(
                            label: 'Más orados',
                            active: _sortByMostPrayed,
                            onTap: () => setState(() => _sortByMostPrayed = true),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.primary,
                      child: _visiblePosts.isEmpty
                          ? ListView(
                              padding: const EdgeInsets.only(top: 100),
                              children: [
                                Center(
                                  child: Text(
                                    'No hay peticiones en esta categoría todavía',
                                    style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
                                  ),
                                ),
                              ],
                            )
                          : ListView.builder(
                              key: const Key('mural_feed_list'),
                              padding: const EdgeInsets.fromLTRB(24, 0, 24, 96),
                              itemCount: _visiblePosts.length,
                              itemBuilder: (context, i) {
                                final post = _visiblePosts[i];
                                return PrayerCard(
                                  post: post,
                                  hasReacted: (emoji) => _reactedKeys.contains('${post.id}|$emoji'),
                                  hasPrayed: _prayedIds.contains(post.id),
                                  isGenerating: _generatingPrayerForId == post.id,
                                  isOwnPost: _isOwnPost(post),
                                  onReact: (emoji) => _handleReact(post.id, emoji),
                                  onPray: () => _handlePray(post.id),
                                  avatarImagePath: _avatarFor(post),
                                );
                              },
                            ),
                    ),
                  ),
                  const AdBannerWidget(),
                ],
              ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _CategoryChip({required this.label, required this.icon, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? Colors.transparent : AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: active ? Colors.white : AppColors.mutedForeground),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.sans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : AppColors.foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortSegment extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SortSegment({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.accent.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? AppColors.accent : AppColors.border),
        ),
        child: Text(
          label,
          style: AppTextStyles.sans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? AppColors.accent : AppColors.mutedForeground,
          ),
        ),
      ),
    );
  }
}
