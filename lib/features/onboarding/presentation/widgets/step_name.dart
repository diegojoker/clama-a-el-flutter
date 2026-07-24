import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'onboarding_primary_button.dart';

/// Step 2: Nombre.
class StepName extends StatefulWidget {
  final String name;
  final ValueChanged<String> onChanged;
  final VoidCallback onNext;

  const StepName({super.key, required this.name, required this.onChanged, required this.onNext});

  @override
  State<StepName> createState() => _StepNameState();
}

class _StepNameState extends State<StepName> {
  late final TextEditingController _controller = TextEditingController(text: widget.name)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final valid = _controller.text.trim().isNotEmpty;
    return Column(
      children: [
        Text(
          '¿Cómo te llamas?',
          textAlign: TextAlign.center,
          style: AppTextStyles.serif(fontSize: 24, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          'Queremos acompañarte de manera personal',
          textAlign: TextAlign.center,
          style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
        ),
        const SizedBox(height: 40),
        TextField(
          controller: _controller,
          textAlign: TextAlign.center,
          onChanged: widget.onChanged,
          style: AppTextStyles.sans(fontSize: 18),
          decoration: InputDecoration(
            hintText: 'Tu nombre...',
            hintStyle: AppTextStyles.sans(fontSize: 18, color: AppColors.mutedForeground),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.border, width: 2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.border, width: 2),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              borderSide: BorderSide(color: AppColors.accent, width: 2),
            ),
          ),
        ),
        const Spacer(),
        OnboardingPrimaryButton(
          label: 'SIGUIENTE →',
          onTap: valid ? widget.onNext : null,
        ),
      ],
    );
  }
}
