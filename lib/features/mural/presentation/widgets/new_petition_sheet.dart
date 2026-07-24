import 'package:flutter/material.dart';
import '../../../../core/constants/mural_categories.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class NewPetitionResult {
  final bool anonymous;
  final String category;
  final String content;

  const NewPetitionResult({required this.anonymous, required this.category, required this.content});
}

Future<NewPetitionResult?> showNewPetitionSheet(BuildContext context) {
  return showModalBottomSheet<NewPetitionResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const _NewPetitionSheetContent(),
  );
}

class _NewPetitionSheetContent extends StatefulWidget {
  const _NewPetitionSheetContent();

  @override
  State<_NewPetitionSheetContent> createState() => _NewPetitionSheetContentState();
}

class _NewPetitionSheetContentState extends State<_NewPetitionSheetContent> {
  final _controller = TextEditingController();
  bool _anonymous = true;
  String? _category;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _canSubmit => _category != null && _controller.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('new_petition_sheet'),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nueva petición', style: AppTextStyles.serif(fontSize: 20, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ToggleOption(
                      label: 'Anónimo',
                      selected: _anonymous,
                      onTap: () => setState(() => _anonymous = true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ToggleOption(
                      label: 'Con nombre',
                      selected: !_anonymous,
                      onTap: () => setState(() => _anonymous = false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Categoría', style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kMuralCategories.map((cat) {
                  final active = cat.label == _category;
                  return InkWell(
                    onTap: () => setState(() => _category = cat.label),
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
                          Icon(cat.icon, size: 14, color: active ? Colors.white : AppColors.foreground),
                          const SizedBox(width: 6),
                          Text(
                            cat.label,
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
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text('Tu petición', style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                minLines: 4,
                maxLines: 8,
                onChanged: (_) => setState(() {}),
                style: AppTextStyles.sans(fontSize: 14),
                decoration: InputDecoration(
                  hintText: '¿Por qué quieres pedir oración?',
                  hintStyle: AppTextStyles.sans(fontSize: 14, color: AppColors.mutedForeground),
                  filled: true,
                  fillColor: AppColors.card,
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _canSubmit
                      ? () => Navigator.of(context).pop(
                            NewPetitionResult(
                              anonymous: _anonymous,
                              category: _category!,
                              content: _controller.text.trim(),
                            ),
                          )
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: Text(
                    'Publicar petición',
                    style: AppTextStyles.sans(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToggleOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleOption({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? Colors.transparent : AppColors.border),
        ),
        child: Text(
          label,
          style: AppTextStyles.sans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.foreground,
          ),
        ),
      ),
    );
  }
}
