import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clama_a_el/data/models/diario_entry.dart';
import 'package:clama_a_el/data/services/app_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('gracias balance initializes to 30 on first read and persists it', () async {
    final storage = AppStorageService();
    expect(await storage.getGraciasBalance(), 30);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('vdd:gracias_balance'), 30);
  });

  test('spendGracias deducts on success and rejects when balance is insufficient', () async {
    final storage = AppStorageService();
    await storage.getGraciasBalance(); // seeds 30

    expect(await storage.spendGracias(3), isTrue);
    expect(await storage.getGraciasBalance(), 27);

    expect(await storage.spendGracias(1000), isFalse);
    expect(await storage.getGraciasBalance(), 27);
  });

  test('addDiarioEntry prepends and persists entries across instances', () async {
    final storage = AppStorageService();
    await storage.addDiarioEntry(DiarioEntry(
      id: '1',
      date: DateTime(2026, 7, 14),
      mood: 'Triste',
      moodEmoji: '😔',
      content: 'primero',
    ));
    await storage.addDiarioEntry(DiarioEntry(
      id: '2',
      date: DateTime(2026, 7, 15),
      mood: 'En paz',
      moodEmoji: '😊',
      content: 'segundo',
    ));

    final entries = await AppStorageService().getDiarioEntries();
    expect(entries.map((e) => e.id).toList(), ['2', '1']);
    expect(entries.first.content, 'segundo');
  });

  test('conversation memory keeps only the most recent 5 summaries, oldest first', () async {
    final storage = AppStorageService();
    for (var i = 1; i <= 7; i++) {
      await storage.addConversationMemory('resumen $i');
    }

    final memory = await storage.getConversationMemory();
    expect(memory, ['resumen 3', 'resumen 4', 'resumen 5', 'resumen 6', 'resumen 7']);
  });

  test('getConversationMemory is empty before any summary is added', () async {
    expect(await AppStorageService().getConversationMemory(), isEmpty);
  });

  test('checkAndMarkFirstHablarOpenToday is true once per day, then false on the same day', () async {
    final storage = AppStorageService();
    expect(await storage.checkAndMarkFirstHablarOpenToday(), isTrue);
    expect(await storage.checkAndMarkFirstHablarOpenToday(), isFalse);
    expect(await storage.checkAndMarkFirstHablarOpenToday(), isFalse);
  });

  test('isSubscriber defaults to false and persists once set', () async {
    final storage = AppStorageService();
    expect(await storage.isSubscriber(), isFalse);

    await storage.setSubscriber(true);
    expect(await storage.isSubscriber(), isTrue);

    await storage.setSubscriber(false);
    expect(await storage.isSubscriber(), isFalse);
  });

  test('interstitial timestamp is null until set, then round-trips', () async {
    final storage = AppStorageService();
    expect(await storage.getLastInterstitialTimestamp(), isNull);

    final now = DateTime.now();
    await storage.setLastInterstitialTimestamp(now);
    final stored = await storage.getLastInterstitialTimestamp();
    expect(stored, isNotNull);
    expect(stored!.millisecondsSinceEpoch, now.millisecondsSinceEpoch);
  });

  test('getFirstInstallDate stamps once (today) on first read and stays fixed after', () async {
    final storage = AppStorageService();
    final first = await storage.getFirstInstallDate();
    final second = await storage.getFirstInstallDate();

    expect(first, second);
    final today = DateTime.now();
    expect(first.year, today.year);
    expect(first.month, today.month);
    expect(first.day, today.day);
  });

  test('temp widget unlocks round-trip per theme and feed isThemeUnlocked', () async {
    final storage = AppStorageService();
    expect(await storage.getTempWidgetUnlocks(), isEmpty);
    expect(await storage.isThemeUnlocked('dorado_sagrado'), isFalse);

    final future = DateTime.now().add(const Duration(hours: 24));
    await storage.setTempWidgetUnlock('dorado_sagrado', future);

    final unlocks = await storage.getTempWidgetUnlocks();
    expect(unlocks.keys, ['dorado_sagrado']);
    expect(unlocks['dorado_sagrado']!.millisecondsSinceEpoch, future.millisecondsSinceEpoch);
    expect(await storage.isThemeUnlocked('dorado_sagrado'), isTrue);

    // A different theme is untouched.
    expect(await storage.isThemeUnlocked('transparente'), isFalse);
  });

  test('isThemeUnlocked is false once a temp unlock has expired', () async {
    final storage = AppStorageService();
    final past = DateTime.now().subtract(const Duration(hours: 1));
    await storage.setTempWidgetUnlock('jardin', past);

    expect(await storage.isThemeUnlocked('jardin'), isFalse);
  });

  test('isThemeUnlocked is true for a permanently unlocked theme regardless of temp state', () async {
    final storage = AppStorageService();
    await storage.unlockTheme('amanecer');

    expect(await storage.isThemeUnlocked('amanecer'), isTrue);
  });

  test('isThemeUnlocked is always true for the default free theme', () async {
    expect(await AppStorageService().isThemeUnlocked(AppStorageService.kDefaultWidgetTheme), isTrue);
  });
}
