import 'package:flutter_test/flutter_test.dart';
import 'package:clama_a_el/data/services/anthropic_service.dart';
import 'package:clama_a_el/data/services/conversation_memory_service.dart';

class _CapturingAnthropicService extends AnthropicService {
  List<AnthropicTurn>? lastMessages;
  String replyToReturn = 'Resumen de prueba.';
  Object? errorToThrow;

  @override
  Future<String> createMessage({
    required String systemPrompt,
    required List<AnthropicTurn> messages,
    int maxTokens = 500,
  }) async {
    lastMessages = messages;
    if (errorToThrow != null) throw errorToThrow!;
    return replyToReturn;
  }
}

void main() {
  test('summarize() returns null immediately for an empty session, without calling the API', () async {
    final anthropic = _CapturingAnthropicService();
    final service = ConversationMemoryService(anthropic);

    final result = await service.summarize(const []);

    expect(result, isNull);
    expect(anthropic.lastMessages, isNull, reason: 'an empty session should never trigger an API call');
  });

  test('summarize() returns the trimmed reply, appending one trailing instruction turn', () async {
    final anthropic = _CapturingAnthropicService()..replyToReturn = '  La persona compartió ansiedad por el trabajo.  ';
    final service = ConversationMemoryService(anthropic);

    final result = await service.summarize(const [
      AnthropicTurn(role: 'user', content: 'Estoy muy estresado por mi trabajo.'),
      AnthropicTurn(role: 'assistant', content: 'Entiendo, cuéntame más.'),
    ]);

    expect(result, 'La persona compartió ansiedad por el trabajo.');
    expect(anthropic.lastMessages!.length, 3);
    expect(anthropic.lastMessages!.last.role, 'user');
  });

  test('summarize() returns null (never throws) on API failure', () async {
    final anthropic = _CapturingAnthropicService()..errorToThrow = Exception('down');
    final service = ConversationMemoryService(anthropic);

    final result = await service.summarize(const [AnthropicTurn(role: 'user', content: 'Hola')]);

    expect(result, isNull);
  });

  test('summarize() returns null for a blank reply', () async {
    final anthropic = _CapturingAnthropicService()..replyToReturn = '   ';
    final service = ConversationMemoryService(anthropic);

    final result = await service.summarize(const [AnthropicTurn(role: 'user', content: 'Hola')]);

    expect(result, isNull);
  });
}
