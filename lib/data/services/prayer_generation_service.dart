import 'dart:developer' as developer;

import 'anthropic_service.dart';

const _kPrayerSystemPrompt =
    'Eres un guía espiritual que escribe oraciones breves y sinceras en español, '
    'inspiradas en la Biblia, para acompañar a alguien que está orando por otra '
    'persona en un mural de oración comunitario. Escribe una oración de 2 a 4 '
    'frases, cálida y personal, basada en la petición y la categoría que se te dan. '
    'Dirígete a Dios directamente. No uses la palabra \'IA\'. No agregues título '
    'ni explicación — responde solo con el texto de la oración.';

const _kFallbackPrayers = {
  'Salud': 'Señor, te pedimos salud y fortaleza para esta persona. Que tu mano '
      'sanadora esté sobre su cuerpo y su espíritu, y que encuentre paz en medio '
      'de la incertidumbre. Amén.',
  'Familia': 'Padre, cuida de esta familia. Que la unión, el perdón y el amor '
      'reinen en su hogar, y que tu paz more entre ellos. Amén.',
  'Trabajo': 'Señor, te pedimos provisión y dirección en este momento de '
      'búsqueda. Que abras puertas y renueves las fuerzas de esta persona. Amén.',
  'Fe': 'Padre, fortalece la fe de esta persona. Que sienta tu presencia '
      'cercana y encuentre en ti la certeza que necesita. Amén.',
  'Otro': 'Señor, ponemos esta petición en tus manos. Que tu voluntad se haga '
      'y que esta persona sienta tu consuelo hoy. Amén.',
};

class GeneratedPrayer {
  final String text;
  final bool usedFallback;

  const GeneratedPrayer({required this.text, required this.usedFallback});
}

/// Generates a short prayer for a Mural petition via the Anthropic API,
/// falling back to a static per-category prayer if the call fails.
class PrayerGenerationService {
  final AnthropicService _anthropic;

  PrayerGenerationService([AnthropicService? anthropic]) : _anthropic = anthropic ?? AnthropicService();

  Future<GeneratedPrayer> generate({required String petitionText, required String category}) async {
    try {
      final reply = await _anthropic.createMessage(
        systemPrompt: _kPrayerSystemPrompt,
        messages: [
          AnthropicTurn(
            role: 'user',
            content: 'Categoría: $category\nPetición: "$petitionText"',
          ),
        ],
        maxTokens: 200,
      );
      if (reply.trim().isEmpty) {
        return GeneratedPrayer(text: _fallback(category), usedFallback: true);
      }
      return GeneratedPrayer(text: reply, usedFallback: false);
    } catch (e, st) {
      developer.log('generate: falling back to canned prayer', name: 'PrayerGenerationService', error: e, stackTrace: st);
      return GeneratedPrayer(text: _fallback(category), usedFallback: true);
    }
  }

  String _fallback(String category) => _kFallbackPrayers[category] ?? _kFallbackPrayers['Otro']!;
}
