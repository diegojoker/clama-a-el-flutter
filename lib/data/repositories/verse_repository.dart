import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../../core/constants/moods.dart';
import '../models/verse.dart';

/// Loads `assets/data/verses_es.json` (ported from the reference app's
/// `src/data/verses.es.json`) and picks a deterministic verse of the day,
/// mirroring `getVerseOfDay` in `lib/verses.ts`.
class VerseRepository {
  List<Verse>? _cache;

  Future<List<Verse>> _loadVerses() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/data/verses_es.json');
    final list = json.decode(raw) as List<dynamic>;
    _cache = list
        .map((e) => Verse.fromJson(e as Map<String, dynamic>))
        .toList();
    return _cache!;
  }

  Future<Verse> getVerseOfDay({DateTime? date}) async {
    final verses = await _loadVerses();
    final d = date ?? DateTime.now();
    final dayNum = DateTime.utc(d.year, d.month, d.day)
            .millisecondsSinceEpoch ~/
        86400000;
    final idx = dayNum % verses.length;
    return verses[(idx + verses.length) % verses.length];
  }

  /// Verses tagged with [temaId] in `verses_es.json`'s `temas` array, for
  /// the Explorar "Versículos por tema" grid.
  Future<List<Verse>> getVersesByTema(String temaId, {int limit = 10}) async {
    final verses = await _loadVerses();
    return verses.where((v) => v.temas.contains(temaId)).take(limit).toList();
  }

  /// A random sample of verses, used for Explorar's simulated AI search.
  Future<List<Verse>> getRandomSample(int count) async {
    final verses = List<Verse>.from(await _loadVerses())..shuffle();
    return verses.take(count).toList();
  }

  /// A verse matching [moodLabel] via [kMoodToTema], for the home screen and
  /// the onboarding widget preview. Falls back to [getVerseOfDay] when no
  /// mood is set or none of its verses are tagged with the mapped tema.
  Future<Verse> getVerseForMood(String? moodLabel) async {
    final tema = moodLabel != null ? kMoodToTema[moodLabel] : null;
    if (tema != null) {
      final matches = await getVersesByTema(tema, limit: 1);
      if (matches.isNotEmpty) return matches.first;
    }
    return getVerseOfDay();
  }
}
