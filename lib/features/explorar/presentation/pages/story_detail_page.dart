import 'package:flutter/material.dart';
import '../../../../core/constants/bible_stories.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Full-text reader for a "Historia Bíblica", ported (with the real story
/// content) from `stories.ts` + the unbuilt `/explorar/historia/:id` route.
class StoryDetailPage extends StatelessWidget {
  final BibleStory story;

  const StoryDetailPage({super.key, required this.story});

  @override
  Widget build(BuildContext context) {
    final paragraphs = story.content.split('\n\n');
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back, color: AppColors.foreground),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                children: [
                  Container(
                    height: 140,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: story.gradient,
                      ),
                    ),
                    child: const Icon(Icons.menu_book_outlined, color: Colors.white70, size: 40),
                  ),
                  const SizedBox(height: 20),
                  Text(story.title, style: AppTextStyles.serif(fontSize: 26, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    story.reference.toUpperCase(),
                    style: AppTextStyles.sans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accent,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (final p in paragraphs) ...[
                    Text(p, style: AppTextStyles.sans(fontSize: 15, height: 1.6)),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
