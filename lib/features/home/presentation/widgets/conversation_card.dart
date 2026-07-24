import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// "¿Qué hay en tu corazón hoy?" card, ported from `routes/home.tsx`.
/// The input placeholder cycles through 3 prompts every 3s with a soft
/// crossfade, matching the reference's `placeholderIdx` interval.
class ConversationCard extends StatefulWidget {
  final ValueChanged<String> onSend;

  const ConversationCard({super.key, required this.onSend});

  @override
  State<ConversationCard> createState() => _ConversationCardState();
}

class _ConversationCardState extends State<ConversationCard> {
  static const _placeholders = [
    'Cuéntame cómo amaneciste...',
    'Escribe lo que sientes...',
    'Estoy aquí para escucharte...',
  ];

  final _controller = TextEditingController();
  Timer? _timer;
  int _placeholderIdx = 0;
  bool _placeholderVisible = true;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      setState(() => _placeholderVisible = false);
      Future.delayed(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        setState(() {
          _placeholderIdx = (_placeholderIdx + 1) % _placeholders.length;
          _placeholderVisible = true;
        });
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    widget.onSend(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '¿Qué hay en tu corazón hoy?',
            style: AppTextStyles.serif(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.white,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _controller,
                        builder: (context, value, _) {
                          if (value.text.isNotEmpty) return const SizedBox.shrink();
                          return AnimatedOpacity(
                            opacity: _placeholderVisible ? 1 : 0,
                            duration: const Duration(milliseconds: 300),
                            child: Text(
                              _placeholders[_placeholderIdx],
                              style: AppTextStyles.sans(
                                fontSize: 14,
                                color: Colors.white.withValues(alpha: 0.5),
                              ),
                            ),
                          );
                        },
                      ),
                      TextField(
                        controller: _controller,
                        onSubmitted: (_) => _send(),
                        style: AppTextStyles.sans(fontSize: 14, color: Colors.white),
                        cursorColor: Colors.white,
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _send,
                  icon: const Icon(Icons.send, size: 18, color: Colors.white),
                  splashRadius: 20,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
