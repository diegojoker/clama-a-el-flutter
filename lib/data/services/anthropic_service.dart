import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;

/// Thrown when [AnthropicService.isConfigured] is false — no API key was
/// injected at build/run time.
class AnthropicNotConfiguredException implements Exception {
  @override
  String toString() => 'ANTHROPIC_API_KEY was not provided via --dart-define.';
}

/// Thrown when the Anthropic API itself returns a non-2xx response.
class AnthropicApiException implements Exception {
  final int statusCode;
  final String body;

  AnthropicApiException(this.statusCode, this.body);

  @override
  String toString() => 'AnthropicApiException($statusCode): $body';
}

/// A single turn in a conversation sent to the Messages API.
class AnthropicTurn {
  final String role; // "user" | "assistant"
  final String content;

  const AnthropicTurn({required this.role, required this.content});

  Map<String, String> toJson() => {'role': role, 'content': content};
}

/// Thin client for the Anthropic Messages API (`POST /v1/messages`), used
/// directly over `http` since there's no official Dart/Flutter SDK — per
/// the Claude API skill's guidance for languages without an SDK.
///
/// The API key is injected at build time via `--dart-define=ANTHROPIC_API_KEY=...`
/// (the Flutter equivalent of an environment variable — mobile apps can't
/// read OS env vars at runtime). **Security note:** any value baked in via
/// `--dart-define` ships inside the compiled app binary and is recoverable
/// by anyone who decompiles it or inspects its network traffic. Shipping a
/// real Anthropic key this way lets it be extracted and used by others at
/// your expense. For a production release, proxy these calls through a
/// backend you control instead of calling the API directly from the client.
class AnthropicService {
  // No hardcoded default — a real key baked into source would end up in
  // git history the moment this repo is pushed anywhere, recoverable by
  // anyone with read access forever after, even if later "removed". Build
  // with --dart-define=ANTHROPIC_API_KEY=... (locally, or as a secret in
  // CI) to supply it; without that flag, isConfigured is false and
  // GuideService/PrayerGenerationService fall back to their canned replies.
  static const _apiKey = String.fromEnvironment('ANTHROPIC_API_KEY');
  static const _model = 'claude-sonnet-4-6';
  static const _endpoint = 'https://api.anthropic.com/v1/messages';
  static const _apiVersion = '2023-06-01';

  bool get isConfigured => _apiKey.isNotEmpty;

  Future<String> createMessage({
    required String systemPrompt,
    required List<AnthropicTurn> messages,
    int maxTokens = 500,
  }) async {
    if (!isConfigured) {
      developer.log('ANTHROPIC_API_KEY is empty — not configured', name: 'AnthropicService');
      throw AnthropicNotConfiguredException();
    }

    developer.log(
      'createMessage: model=$_model keyPrefix=${_apiKey.substring(0, 15)}... '
      'keyLength=${_apiKey.length} messages=${messages.length}',
      name: 'AnthropicService',
    );

    final http.Response response;
    try {
      response = await http
          .post(
            Uri.parse(_endpoint),
            headers: {
              'Content-Type': 'application/json',
              'x-api-key': _apiKey,
              'anthropic-version': _apiVersion,
            },
            body: jsonEncode({
              'model': _model,
              'max_tokens': maxTokens,
              'system': systemPrompt,
              'messages': messages.map((m) => m.toJson()).toList(),
            }),
          )
          .timeout(const Duration(seconds: 30));
    } catch (e, st) {
      developer.log('createMessage: network/timeout error', name: 'AnthropicService', error: e, stackTrace: st);
      rethrow;
    }

    developer.log('createMessage: statusCode=${response.statusCode}', name: 'AnthropicService');

    if (response.statusCode != 200) {
      developer.log('createMessage: error body=${response.body}', name: 'AnthropicService');
      throw AnthropicApiException(response.statusCode, response.body);
    }

    final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final content = data['content'] as List<dynamic>;
    final textBlock = content.firstWhere(
      (b) => b['type'] == 'text',
      orElse: () => null,
    );
    return (textBlock?['text'] as String?)?.trim() ?? '';
  }
}
