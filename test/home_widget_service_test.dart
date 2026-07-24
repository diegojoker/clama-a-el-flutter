import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clama_a_el/data/models/verse.dart';
import 'package:clama_a_el/data/services/home_widget_service.dart';

const _homeWidgetChannel = MethodChannel('home_widget');

const _verse = Verse(
  reference: 'Juan 3:16',
  text: 'Porque de tal manera amó Dios al mundo.',
  book: 'Juan',
  chapter: 3,
  verse: 16,
);

/// Covers `syncAll`'s `temp_unlock_expires_at` handling — the key
/// `ClamaWidgetRenderer.kt` reads to decide whether a temp-unlocked theme's
/// 24h window has passed. It must always be written (never just omitted),
/// as "0" when there's no restriction, so applying a permanent/free theme
/// after a previously temp-unlocked one actually clears the old expiry.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final saved = <String, String>{};

  setUp(() {
    saved.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_homeWidgetChannel, (
      call,
    ) async {
      if (call.method == 'saveWidgetData') {
        final args = call.arguments as Map;
        saved[args['id'] as String] = args['data'] as String;
        return true;
      }
      if (call.method == 'updateWidget') return true;
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_homeWidgetChannel, null);
  });

  test('syncAll writes "0" for temp_unlock_expires_at when none is provided', () async {
    await HomeWidgetService().syncAll(verse: _verse, themeId: 'clasico');
    expect(saved['temp_unlock_expires_at'], '0');
  });

  test('syncAll writes the real epoch millis when a temp unlock expiry is provided', () async {
    final expiresAt = DateTime.now().add(const Duration(hours: 24));
    await HomeWidgetService().syncAll(verse: _verse, themeId: 'dorado_sagrado', tempUnlockExpiresAt: expiresAt);
    expect(saved['temp_unlock_expires_at'], expiresAt.millisecondsSinceEpoch.toString());
  });
}
