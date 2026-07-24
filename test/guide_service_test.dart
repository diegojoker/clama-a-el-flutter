import 'package:flutter_test/flutter_test.dart';
import 'package:clama_a_el/data/services/anthropic_service.dart';
import 'package:clama_a_el/data/services/guide_service.dart';

/// Captures whatever `GuideService` sends to the Anthropic API, so the
/// system prompt's structure can be asserted on directly instead of
/// inferring it from live network behavior.
class _CapturingAnthropicService extends AnthropicService {
  String? lastSystemPrompt;
  List<AnthropicTurn>? lastMessages;
  String replyToReturn = 'Respuesta de prueba.';
  Object? errorToThrow;

  @override
  Future<String> createMessage({
    required String systemPrompt,
    required List<AnthropicTurn> messages,
    int maxTokens = 500,
  }) async {
    lastSystemPrompt = systemPrompt;
    lastMessages = messages;
    if (errorToThrow != null) throw errorToThrow!;
    return replyToReturn;
  }
}

void main() {
  test('respond() system prompt keeps the 5-step flow, the 150-word cap, and the no-emoji rule', () async {
    final anthropic = _CapturingAnthropicService();
    final guide = GuideService(anthropic);

    await guide.respond(userMessage: 'Hola', mood: null, graciasBalance: 30);

    final prompt = anthropic.lastSystemPrompt!;
    expect(prompt, contains('1. Escuchar'));
    expect(prompt, contains('2. Validar la emoción'));
    expect(prompt, contains('3. Reflejar'));
    expect(prompt, contains('4. Esperanza bíblica'));
    expect(prompt, contains('5. Invitar a un paso pequeño'));
    expect(prompt, contains('nunca respondas a un desahogo solo con un versículo directo'));
    expect(prompt, contains('la escucha viene siempre antes que el consejo'));
    expect(prompt, contains('Máximo 150 palabras por respuesta'));
    expect(prompt, contains('Nunca uses emojis en tus respuestas'));
    expect(prompt, contains('Nunca menciones que eres una IA'));
  });

  test('respond() only injects the memory block when summaries are present, with the "only if relevant" guard', () async {
    final anthropic = _CapturingAnthropicService();
    final guide = GuideService(anthropic);

    await guide.respond(userMessage: 'Hola', mood: null, graciasBalance: 30);
    expect(anthropic.lastSystemPrompt, isNot(contains('MEMORIA DE CONVERSACIONES ANTERIORES')));

    await guide.respond(
      userMessage: 'Hola de nuevo',
      mood: null,
      graciasBalance: 30,
      memorySummaries: const ['La persona mencionó estrés laboral y pidió oración por una entrevista.'],
    );
    final prompt = anthropic.lastSystemPrompt!;
    expect(prompt, contains('MEMORIA DE CONVERSACIONES ANTERIORES'));
    expect(prompt, contains('estrés laboral'));
    expect(prompt, contains('SOLO cuando sea genuinamente relevante'));
    expect(prompt, contains('nunca en tu primer mensaje sin contexto'));
  });

  test('respond() still mentions the monthly plan nudge only when gracias are low', () async {
    final anthropic = _CapturingAnthropicService();
    final guide = GuideService(anthropic);

    await guide.respond(userMessage: 'Hola', mood: null, graciasBalance: 30);
    expect(anthropic.lastSystemPrompt, isNot(contains('Esta persona tiene pocas gracias restantes')));

    await guide.respond(userMessage: 'Hola', mood: null, graciasBalance: kLowGraciasThreshold);
    expect(anthropic.lastSystemPrompt, contains('Esta persona tiene pocas gracias restantes'));
  });

  test('respond() falls back to the canned Salmos 34:18 reply on any error', () async {
    final anthropic = _CapturingAnthropicService()..errorToThrow = Exception('network down');
    final guide = GuideService(anthropic);

    final response = await guide.respond(userMessage: 'Hola', mood: null, graciasBalance: 30);
    expect(response.usedFallback, isTrue);
    expect(response.text, contains('Salmos 34:18'));
  });

  test('openingCheckIn() includes mood-adapted tone guidance and defers the plan mention', () async {
    final anthropic = _CapturingAnthropicService();
    final guide = GuideService(anthropic);

    final response = await guide.openingCheckIn(mood: 'Ansioso', graciasBalance: 2);

    final prompt = anthropic.lastSystemPrompt!;
    expect(prompt, contains('CHECK-IN DE APERTURA'));
    expect(prompt, contains('invita a la calma sin minimizar'));
    expect(prompt, contains('no el momento de mencionar el plan mensual'));
    // The low-gracias block from respond() still exists as general guidance,
    // but the check-in block explicitly tells the model to hold off on it.
    expect(prompt, contains('Esta persona tiene pocas gracias restantes'));
    expect(response.usedFallback, isFalse);
    expect(response.text, 'Respuesta de prueba.');
  });

  test('openingCheckIn() sends a placeholder opening turn, not a real user message', () async {
    final anthropic = _CapturingAnthropicService();
    final guide = GuideService(anthropic);

    await guide.openingCheckIn(mood: 'En paz', graciasBalance: 30);

    expect(anthropic.lastMessages!.length, 1);
    expect(anthropic.lastMessages!.single.role, 'user');
    expect(anthropic.lastMessages!.single.content, contains('Aún no ha escrito nada'));
  });

  test('openingCheckIn() fails silently (empty text, no canned fallback) on error', () async {
    final anthropic = _CapturingAnthropicService()..errorToThrow = Exception('network down');
    final guide = GuideService(anthropic);

    final response = await guide.openingCheckIn(mood: null, graciasBalance: 30);
    expect(response.text, isEmpty);
    expect(response.usedFallback, isTrue);
  });
}
