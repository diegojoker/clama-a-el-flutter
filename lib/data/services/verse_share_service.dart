import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import '../models/verse.dart';
import '../../features/widget_store/models/widget_theme.dart';
import '../../shared/widgets/verse_share_card.dart';

/// Renders [VerseShareCard] off-screen to a PNG and hands it to the system
/// share sheet — used by every "Compartir" action on a verse (Home's verse
/// of the day, Explorar, Mis Versículos). See [showVerseShareOptions] for
/// the format-picker UI that calls this.
class VerseShareService {
  static final VerseShareService _instance = VerseShareService._();
  factory VerseShareService() => _instance;
  VerseShareService._();

  final _controller = ScreenshotController();

  Future<void> shareVerseAsImage(
    Verse verse, {
    WidgetTheme? theme,
    ShareImageFormat format = ShareImageFormat.square,
  }) async {
    final targetSize = format == ShareImageFormat.stories ? const Size(1080, 1920) : const Size(1080, 1080);
    final bytes = await _controller.captureFromWidget(
      VerseShareCard(verse: verse, theme: theme, format: format),
      targetSize: targetSize,
      pixelRatio: 1,
      delay: const Duration(milliseconds: 50),
    );

    final dir = await getTemporaryDirectory();
    final suffix = format == ShareImageFormat.stories ? 'stories' : 'square';
    final file = File('${dir.path}/clama_a_el_verse_${suffix}_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes);

    await Share.shareXFiles(
      [XFile(file.path)],
      text: '"${verse.text}" — ${verse.reference}\n\nClama a Él',
    );
  }
}
