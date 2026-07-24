import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/constants/mural_categories.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/mural_post.dart';
import '../../../diario/presentation/pages/diario_page.dart' show relativeDate;

class PrayerCard extends StatelessWidget {
  final MuralPost post;
  final bool Function(String emoji) hasReacted;
  final bool hasPrayed;
  final bool isGenerating;

  /// True when [post] was authored by this device's own user (see
  /// `MuralPage._isOwnPost`) — reacting to or praying for your own petition
  /// doesn't make sense, so both actions are disabled.
  final bool isOwnPost;
  final ValueChanged<String> onReact;
  final VoidCallback onPray;

  /// Only set when [post] was authored by this device's own user — shows
  /// their chosen profile photo instead of the generic initial/emoji
  /// circle. Never applied to other authors' posts (seeded or otherwise),
  /// since this app has no real per-author photo data.
  final String? avatarImagePath;

  const PrayerCard({
    super.key,
    required this.post,
    required this.hasReacted,
    required this.hasPrayed,
    this.isGenerating = false,
    this.isOwnPost = false,
    required this.onReact,
    required this.onPray,
    this.avatarImagePath,
  });

  IconData get _categoryIcon =>
      kMuralCategories.firstWhere((c) => c.label == post.category, orElse: () => kMuralCategories.last).icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary,
                backgroundImage: avatarImagePath != null ? FileImage(File(avatarImagePath!)) : null,
                child: avatarImagePath != null
                    ? null
                    : post.anonymous
                        ? const Text('🙏', style: TextStyle(fontSize: 16))
                        : Text(
                            post.displayName.isEmpty ? '?' : post.displayName.substring(0, 1).toUpperCase(),
                            style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                          ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.displayName,
                      style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      relativeDate(post.date),
                      style: AppTextStyles.sans(fontSize: 11, color: AppColors.mutedForeground),
                    ),
                  ],
                ),
              ),
              if (post.mood != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(post.mood!, style: AppTextStyles.sans(fontSize: 11, color: AppColors.mutedForeground)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_categoryIcon, size: 12, color: AppColors.accent),
                const SizedBox(width: 4),
                Text(
                  post.category,
                  style: AppTextStyles.sans(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.accent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(post.content, style: AppTextStyles.sans(fontSize: 14, color: AppColors.foreground, height: 1.4)),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final emoji in kMuralReactionEmojis) ...[
                _ReactionButton(
                  emoji: emoji,
                  count: post.reactions[emoji] ?? 0,
                  active: hasReacted(emoji),
                  enabled: !isOwnPost,
                  onTap: () => onReact(emoji),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: (hasPrayed || isGenerating || isOwnPost) ? null : onPray,
              style: ElevatedButton.styleFrom(
                backgroundColor: hasPrayed ? AppColors.background : AppColors.primary,
                foregroundColor: hasPrayed ? AppColors.mutedForeground : Colors.white,
                disabledBackgroundColor: hasPrayed ? AppColors.background : AppColors.primary.withValues(alpha: 0.6),
                disabledForegroundColor: hasPrayed ? AppColors.mutedForeground : Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: hasPrayed ? BorderSide(color: AppColors.border) : BorderSide.none,
                ),
              ),
              child: isGenerating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(
                      isOwnPost
                          ? 'Es tu propia petición · ${post.prayCount} oraron'
                          : hasPrayed
                              ? 'Ya oraste 🙏 · ${post.prayCount} oraron'
                              : 'Orar por esta persona +1 gracia',
                      style: AppTextStyles.sans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: hasPrayed ? AppColors.mutedForeground : Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReactionButton extends StatelessWidget {
  final String emoji;
  final int count;
  final bool active;
  final bool enabled;
  final VoidCallback onTap;

  const _ReactionButton({
    required this.emoji,
    required this.count,
    required this.active,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: active ? AppColors.accent.withValues(alpha: 0.15) : AppColors.background,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: active ? AppColors.accent : AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 4),
              Text(
                '$count',
                style: AppTextStyles.sans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: active ? AppColors.accent : AppColors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
