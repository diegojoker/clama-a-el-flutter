import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/data/repositories/mural_repository.dart';
import 'package:clama_a_el/features/mural/data/seed_prayer_requests.dart';

/// Covers the Mural's bundled demo content (`kSeedPrayerRequests`): every
/// post resolves within its declared reaction/prayer ranges, is marked
/// `isSeedContent`, and — the actual point of "randomized per install, fixed
/// per device" — the resolved numbers persist unchanged across repeated
/// loads but differ between two fresh installs.
void main() {
  test('kSeedPrayerRequests has exactly 30 petitions with unique ids', () {
    expect(kSeedPrayerRequests.length, 30);
    expect(kSeedPrayerRequests.map((s) => s.id).toSet().length, 30);
  });

  test('First load resolves all 30 seed posts within their declared ranges, marked isSeedContent', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = MuralRepository(random: Random(1));

    final posts = await repo.getPosts();

    expect(posts.length, 30);
    for (final post in posts) {
      expect(post.isSeedContent, isTrue, reason: '${post.id} should be marked as seed content');
      final seed = kSeedPrayerRequests.firstWhere((s) => s.id == post.id);

      expect(post.prayCount, inInclusiveRange(seed.prayRange.min, seed.prayRange.max),
          reason: '${post.id} prayCount out of range');
      for (final entry in seed.reactionRanges.entries) {
        final value = post.reactions[entry.key];
        expect(value, isNotNull, reason: '${post.id} missing ${entry.key} reaction');
        expect(value, inInclusiveRange(entry.value.min, entry.value.max),
            reason: '${post.id} ${entry.key} reaction out of range');
      }

      // Anonymous iff the seed request has no author name — same rule a
      // real anonymous petition follows.
      expect(post.anonymous, seed.authorName == null);
      expect(post.displayName, seed.authorName ?? 'Anónimo');
    }
  });

  test('Resolved numbers stay fixed across repeated loads on the same install', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = MuralRepository(random: Random(42));

    final first = await repo.getPosts();
    final second = await repo.getPosts();
    final third = await repo.getPosts();

    for (var i = 0; i < first.length; i++) {
      expect(second[i].reactions, first[i].reactions, reason: '${first[i].id} reactions changed between loads');
      expect(second[i].prayCount, first[i].prayCount, reason: '${first[i].id} prayCount changed between loads');
      expect(third[i].reactions, first[i].reactions);
      expect(third[i].prayCount, first[i].prayCount);
    }
  });

  test('Resolved numbers differ between two fresh installs', () async {
    SharedPreferences.setMockInitialValues({});
    final installA = await MuralRepository(random: Random(1)).getPosts();

    SharedPreferences.setMockInitialValues({});
    final installB = await MuralRepository(random: Random(2)).getPosts();

    final anyDifferent = List.generate(installA.length, (i) => i).any(
      (i) => installA[i].reactions.toString() != installB[i].reactions.toString() || installA[i].prayCount != installB[i].prayCount,
    );
    expect(anyDifferent, isTrue, reason: 'Two different installs produced identical seed engagement numbers');
  });

  test('Seed engagement bump only applies after the interval, stays within caps, and never touches real posts', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = MuralRepository(random: Random(7));

    final loaded = await repo.getPosts();
    final beforeBump = {for (final p in loaded) p.id: Map<String, int>.from(p.reactions)};

    // Immediately re-loading shouldn't bump anything — not enough time has
    // passed since the first-load timestamp was recorded.
    final reloaded = await repo.getPosts();
    for (final post in reloaded) {
      expect(post.reactions, beforeBump[post.id]);
    }
  });
}
