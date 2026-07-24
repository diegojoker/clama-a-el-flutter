import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/mural/data/seed_prayer_requests.dart';
import '../models/mural_post.dart';

/// Persists the Mural de Oración feed (`vdd:mural_posts`) plus the current
/// user's own reaction/prayer history, so each reaction or "Orar por esta
/// persona" only ever rewards once per post.
class MuralRepository {
  static const _kPosts = 'vdd:mural_posts';
  static const _kReacted = 'vdd:mural_reacted';
  static const _kPrayed = 'vdd:mural_prayed';
  static const _kSeedLastBump = 'vdd:mural_seed_last_bump';

  /// How often a random seed post gets a small engagement bump — see
  /// [_maybeBumpSeedEngagement]. Checked (cheaply) every time [getPosts] is
  /// called; only actually mutates once this much time has passed.
  static const _kBumpInterval = Duration(days: 3);

  /// Ceilings so the "keep it alive" bump can't run away over a long-lived
  /// install — roughly 2x the highest seed range per emoji.
  static const _kReactionCaps = {'🙏': 70, '❤️': 40, '✨': 24};

  final Random _random;

  MuralRepository({Random? random}) : _random = random ?? Random();

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// Turns [kSeedPrayerRequests] into real posts, rolling one number inside
  /// each range per post — this only ever runs once per install (the very
  /// first [getPosts] call, when nothing is persisted yet), so the numbers
  /// vary between installs but never change on their own afterwards, apart
  /// from the deliberate, occasional [_maybeBumpSeedEngagement] nudge.
  List<MuralPost> _resolveSeedPosts() {
    final now = DateTime.now();
    return kSeedPrayerRequests.map((seed) {
      final reactions = {
        for (final entry in seed.reactionRanges.entries) entry.key: _roll(entry.value),
      };
      return MuralPost(
        id: seed.id,
        date: now.subtract(seed.agoAgo),
        anonymous: seed.authorName == null,
        authorName: seed.authorName,
        category: seed.category,
        mood: seed.mood,
        content: seed.content,
        reactions: reactions,
        prayCount: _roll(seed.prayRange),
        isSeedContent: true,
      );
    }).toList();
  }

  int _roll(SeedReactionRange range) => range.min + _random.nextInt(range.max - range.min + 1);

  Future<List<MuralPost>> getPosts() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kPosts);
    if (raw == null) {
      final seeded = _resolveSeedPosts();
      await _savePosts(prefs, seeded);
      await prefs.setString(_kSeedLastBump, DateTime.now().toIso8601String());
      return seeded;
    }
    final list = json.decode(raw) as List<dynamic>;
    final posts = list.map((e) => MuralPost.fromJson(e as Map<String, dynamic>)).toList();
    return _maybeBumpSeedEngagement(prefs, posts);
  }

  /// Every [_kBumpInterval] or so, nudges one random reaction on one random
  /// seed post by +1..+3 (capped per [_kReactionCaps]) — a subtle sign the
  /// Mural is still "alive" over time, independent of the current user's own
  /// activity. Never touches real (non-seed) posts.
  Future<List<MuralPost>> _maybeBumpSeedEngagement(SharedPreferences prefs, List<MuralPost> posts) async {
    final lastBumpRaw = prefs.getString(_kSeedLastBump);
    final lastBump = lastBumpRaw != null ? DateTime.tryParse(lastBumpRaw) : null;
    final due = lastBump == null || DateTime.now().difference(lastBump) >= _kBumpInterval;
    if (!due) return posts;

    final seedIndexes = [for (var i = 0; i < posts.length; i++) if (posts[i].isSeedContent) i];
    if (seedIndexes.isEmpty) {
      await prefs.setString(_kSeedLastBump, DateTime.now().toIso8601String());
      return posts;
    }

    final index = seedIndexes[_random.nextInt(seedIndexes.length)];
    final post = posts[index];
    final emoji = kMuralReactionEmojis[_random.nextInt(kMuralReactionEmojis.length)];
    final cap = _kReactionCaps[emoji] ?? 999;
    final current = post.reactions[emoji] ?? 0;
    if (current < cap) {
      final bump = 1 + _random.nextInt(3);
      final reactions = Map<String, int>.from(post.reactions);
      reactions[emoji] = (current + bump).clamp(0, cap);
      posts[index] = post.copyWith(reactions: reactions);
      await _savePosts(prefs, posts);
    }
    await prefs.setString(_kSeedLastBump, DateTime.now().toIso8601String());
    return posts;
  }

  Future<void> _savePosts(SharedPreferences prefs, List<MuralPost> posts) async {
    await prefs.setString(_kPosts, json.encode(posts.map((p) => p.toJson()).toList()));
  }

  Future<void> addPost(MuralPost post) async {
    final prefs = await _prefs;
    final posts = await getPosts();
    posts.insert(0, post);
    await _savePosts(prefs, posts);
  }

  Future<Set<String>> getReactedKeys() async {
    final prefs = await _prefs;
    return (prefs.getStringList(_kReacted) ?? []).toSet();
  }

  Future<Set<String>> getPrayedPostIds() async {
    final prefs = await _prefs;
    return (prefs.getStringList(_kPrayed) ?? []).toSet();
  }

  /// Adds the user's reaction to [postId]. Returns `false` (no-op) if this
  /// device already reacted with [emoji] on that post.
  Future<bool> react(String postId, String emoji) async {
    final prefs = await _prefs;
    final reactedKeys = await getReactedKeys();
    final key = '$postId|$emoji';
    if (reactedKeys.contains(key)) return false;

    final posts = await getPosts();
    final index = posts.indexWhere((p) => p.id == postId);
    if (index == -1) return false;

    final post = posts[index];
    final reactions = Map<String, int>.from(post.reactions);
    reactions[emoji] = (reactions[emoji] ?? 0) + 1;
    posts[index] = post.copyWith(reactions: reactions);

    await _savePosts(prefs, posts);
    await prefs.setStringList(_kReacted, [...reactedKeys, key]);
    return true;
  }

  /// Records that the user prayed for [postId], bumping its prayer count.
  /// Returns `false` (no-op, no gracias should be awarded) if the user
  /// already prayed for this post.
  Future<bool> prayFor(String postId) async {
    final prefs = await _prefs;
    final prayed = await getPrayedPostIds();
    if (prayed.contains(postId)) return false;

    final posts = await getPosts();
    final index = posts.indexWhere((p) => p.id == postId);
    if (index == -1) return false;

    final post = posts[index];
    posts[index] = post.copyWith(prayCount: post.prayCount + 1);

    await _savePosts(prefs, posts);
    await prefs.setStringList(_kPrayed, [...prayed, postId]);
    return true;
  }
}
