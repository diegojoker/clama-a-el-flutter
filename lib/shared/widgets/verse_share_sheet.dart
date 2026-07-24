import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/verse.dart';
import '../../data/services/app_storage_service.dart';
import '../../data/services/verse_share_service.dart';
import '../../features/widget_store/data/widget_theme_catalog.dart';
import 'verse_share_card.dart';
import 'widget_theme_picker_sheet.dart';

/// Two-step "Compartir" flow: pick which widget theme's look the share
/// image should use (offered from the user's unlocked themes, Clásico
/// always included), then pick square vs. Stories, then generate and share
/// via [VerseShareService]. Shared by every "Compartir" button on a verse
/// (Home, Explorar, Mis Versículos).
Future<void> showVerseShareOptions(BuildContext context, Verse verse) async {
  final unlockedIds = await AppStorageService().getUnlockedThemes();
  final availableThemes = kWidgetThemes.where((t) => unlockedIds.contains(t.id)).toList();
  if (!context.mounted) return;

  final theme = await showWidgetThemePicker(
    context,
    themes: availableThemes,
    title: '¿Con qué tema quieres compartir?',
  );
  if (theme == null || !context.mounted) return;

  final format = await showModalBottomSheet<ShareImageFormat>(
    context: context,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const _FormatPickerContent(),
  );
  if (format == null || !context.mounted) return;

  await VerseShareService().shareVerseAsImage(verse, theme: theme, format: format);
}

class _FormatPickerContent extends StatelessWidget {
  const _FormatPickerContent();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿Qué formato prefieres?',
              style: AppTextStyles.serif(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            _FormatOptionTile(
              icon: Icons.crop_square,
              title: 'Cuadrado (1:1)',
              subtitle: 'Ideal para publicar o enviar por chat',
              onTap: () => Navigator.of(context).pop(ShareImageFormat.square),
            ),
            const SizedBox(height: 10),
            _FormatOptionTile(
              icon: Icons.crop_portrait,
              title: 'Stories (9:16)',
              subtitle: 'Formato vertical para Instagram/WhatsApp Stories',
              onTap: () => Navigator.of(context).pop(ShareImageFormat.stories),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormatOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _FormatOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: AppColors.accent),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTextStyles.sans(fontSize: 12, color: AppColors.mutedForeground)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: AppColors.mutedForeground),
            ],
          ),
        ),
      ),
    );
  }
}
