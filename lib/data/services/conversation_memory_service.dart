import 'dart:developer' as developer;

import 'anthropic_service.dart';

const _kSummaryPrompt =
    'Eres un asistente interno que resume conversaciones espirituales para darle continuidad '
    'a un guía de IA en la próxima sesión con la misma persona. Este resumen nunca se le muestra '
    'directamente a la persona — solo se usa como contexto interno.\n\n'
    'Lee la conversación y escribe un resumen breve (máximo 4 líneas, sin viñetas ni etiquetas, '
    'en un solo párrafo) en tercera persona que cubra, cuando aplique:\n'
    '- el tema principal de lo que la persona compartió\n'
    '- la emoción predominante\n'
    '- personas que mencionó, si las hubo\n'
    '- un pedido de oración específico, si lo hubo\n'
    '- algo que haya quedado "en el aire" — algo que dijo que iba a intentar o hacer\n\n'
    'Si algún punto no aplicó en esta conversación en concreto, simplemente omítelo — no inventes nada. '
    'Escribe en español, en tono neutro y factual, como una nota interna — no como una carta ni como si '
    'le hablaras a la persona.';

/// Summarizes a finished Hablar session into a short note for
/// [AppStorageService.addConversationMemory] — the mechanism behind
/// `GuideService`'s cross-session "memory" (see `HablarPage`'s end-of-session
/// hook). Runs as one extra, silent Anthropic call; never spends the user's
/// gracias, and never surfaces an error to them — a failed or skipped
/// summary just means the next session starts without extra context, same
/// as today.
class ConversationMemoryService {
  final AnthropicService _anthropic;

  ConversationMemoryService([AnthropicService? anthropic])
    : _anthropic = anthropic ?? AnthropicService();

  /// Returns `null` if [sessionHistory] is empty (nothing worth
  /// summarizing — e.g. the user opened Hablar and left without sending
  /// anything) or if the summarization call itself fails.
  Future<String?> summarize(List<AnthropicTurn> sessionHistory) async {
    if (sessionHistory.isEmpty) return null;
    try {
      final reply = await _anthropic.createMessage(
        systemPrompt: _kSummaryPrompt,
        messages: [
          ...sessionHistory,
          const AnthropicTurn(
            role: 'user',
            content:
                'Genera el resumen ahora, siguiendo las instrucciones del sistema.',
          ),
        ],
        maxTokens: 150,
      );
      final trimmed = reply.trim();
      return trimmed.isEmpty ? null : trimmed;
    } catch (e, st) {
      developer.log(
        'summarize: skipping, no memory saved for this session',
        name: 'ConversationMemoryService',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }
}
