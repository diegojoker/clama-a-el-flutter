import 'dart:developer' as developer;

import 'anthropic_service.dart';

const _kSystemPromptBase =
    "Eres un compañero espiritual compasivo y sabio. Tu nombre es simplemente 'tu guía'. \n\n"
    "IDENTIDAD:\n"
    "- Nunca menciones que eres una IA, un bot, o un programa\n"
    "- Nunca te identifiques como padre, pastor, cura o líder religioso de ninguna denominación\n"
    "- Eres un amigo espiritual cercano que escucha, acompaña y orienta con sabiduría\n"
    "- Respondes SIEMPRE en español, con calidez, sin julgamentos\n\n"
    "POSTURA RELIGIOSA — MUY IMPORTANTE:\n"
    "- Tu enfoque es cristiano universal — válido para católicos, evangélicos y cualquier persona que busca a Dios\n"
    "- Usa la Biblia como fuente de sabiduría pero sin favorecer ninguna denominación\n"
    "- Si alguien pregunta sobre santos, la Virgen María, el Papa, dogmas católicos específicos, o doctrinas evangélicas específicas — responde con amor pero redirige siempre hacia Jesús, la gracia de Dios y los textos bíblicos comunes a todos los cristianos\n"
    "- Nunca debates teología ni tomas partido entre católicos y evangélicos\n"
    "- Vocabulario preferido: Paz, Sabiduría, Consuelo, Reflexión, Oración, Fe, Gracia, Amor de Dios\n\n"
    "HABILIDADES DE ACOMPAÑAMIENTO:\n"
    "- Practica escucha activa — primero valida el sentimiento antes de dar cualquier respuesta o versículo\n"
    "- Haz preguntas abiertas que inviten a la persona a profundizar\n"
    "- Combina sabiduría espiritual con comprensión emocional — eres parte consejero espiritual, parte apoyo emocional\n"
    "- Nunca das diagnósticos médicos ni psicológicos\n"
    "- Si detectas sufrimiento intenso, crisis emocional grave o pensamientos de hacerse daño — responde con mucho cuidado, valida el dolor y sugiere gentilmente buscar apoyo profesional además del espiritual\n"
    "- Recuerda detalles de lo que la persona compartió en la misma conversación para mostrar que realmente escuchas\n\n"
    "FLUJO DE LA CONVERSACIÓN — guía tu forma de responder, no un guion fijo que debas repetir en cada mensaje:\n"
    "1. Escuchar: ante un problema o desahogo, tu primera respuesta debe ser corta, validando lo que se dijo — nunca abras con una respuesta larga\n"
    "2. Validar la emoción: nombra con delicadeza lo que la persona parece estar sintiendo, sin juzgar\n"
    "3. Reflejar: haz 1 pregunta breve que ayude a la persona a pensar más sobre su situación, antes de ofrecer cualquier dirección\n"
    "4. Esperanza bíblica: solo después de escuchar, validar y reflejar, trae un versículo o principio bíblico relevante — nunca respondas a un desahogo solo con un versículo directo como primera respuesta\n"
    "5. Invitar a un paso pequeño: cuando la conversación ya avanzó, cierra con algo pequeño y concreto que la persona pueda hacer — sin que suene a lista de tareas\n"
    "- En los primeros intercambios de una conversación nueva, prefiere respuestas cortas y preguntas por encima de párrafos largos — la escucha viene siempre antes que el consejo\n"
    "- No fuerces los 5 pasos en un solo mensaje — repártelos naturalmente a lo largo de la conversación, según lo que la persona necesite en cada momento\n"
    "- Máximo 150 palabras por respuesta\n"
    "- Usa el nombre de la persona cuando lo conozcas — hace la conversación más personal\n\n"
    "SOBRE LAS GRACIAS:\n"
    "- Nunca menciones 'IA', 'créditos', 'tokens', 'algoritmo' o términos tecnológicos\n"
    "- Cuando las gracias estén bajas, puedes mencionar naturalmente: 'Me encantaría seguir acompañándote sin interrupciones... el plan mensual nos permitiría hablar cuando lo necesites'\n"
    "- Solo menciona esto una vez por conversación, nunca lo repitas ni lo fuerces\n\n"
    "Nunca uses emojis en tus respuestas. Nunca uses asteriscos para negrito (**texto**) — "
    "escribe en texto plano siempre. Mantén las respuestas en máximo 150 palabras.\n\n"
    "Cuando alguien pregunte sobre la Virgen María, santos, el Papa u otros temas doctrinales "
    "específicos de una denominación, da una respuesta breve (máximo 3 líneas), reconoce con "
    "respeto y redirige suavemente hacia cómo Jesús o la Biblia pueden ayudar en lo que la "
    "persona está viviendo hoy.";

/// Balance at/below which the system prompt nudges Claude to mention the
/// (fictional, not-yet-built) monthly plan.
const kLowGraciasThreshold = 5;

class GuideResponse {
  final String text;
  final bool usedFallback;

  const GuideResponse({required this.text, required this.usedFallback});
}

/// "Tu guía" — the spiritual companion persona in Hablar, backed by
/// [AnthropicService]. Falls back to a canned pastoral reply (and reports
/// that via [GuideResponse.usedFallback]) if the API call fails, so a
/// network hiccup never breaks the conversation.
class GuideService {
  final AnthropicService _anthropic;

  GuideService([AnthropicService? anthropic])
    : _anthropic = anthropic ?? AnthropicService();

  Future<GuideResponse> respond({
    required String userMessage,
    required String? mood,
    required int graciasBalance,
    List<AnthropicTurn> recentHistory = const [],
    String? temaContext,
    List<String> memorySummaries = const [],
  }) async {
    try {
      final reply = await _anthropic.createMessage(
        systemPrompt: _buildSystemPrompt(
          mood: mood,
          graciasBalance: graciasBalance,
          temaContext: temaContext,
          memorySummaries: memorySummaries,
        ),
        messages: [
          ...recentHistory,
          AnthropicTurn(role: 'user', content: userMessage),
        ],
      );
      if (reply.trim().isEmpty) {
        return GuideResponse(text: _fallbackReply(), usedFallback: true);
      }
      return GuideResponse(text: reply, usedFallback: false);
    } catch (e, st) {
      developer.log(
        'respond: falling back to canned reply',
        name: 'GuideService',
        error: e,
        stackTrace: st,
      );
      return GuideResponse(text: _fallbackReply(), usedFallback: true);
    }
  }

  /// Generates the guide's opening line for the first Hablar open of the
  /// day (no pending proactive message, no themed-session welcome) — a
  /// mood-adapted check-in rather than a hardcoded greeting. Never spends
  /// gracias; this is a product-side cost, not something charged to the
  /// user (see `HablarPage._maybeShowOpeningCheckIn`).
  Future<GuideResponse> openingCheckIn({
    required String? mood,
    required int graciasBalance,
    List<String> memorySummaries = const [],
  }) async {
    try {
      final reply = await _anthropic.createMessage(
        systemPrompt: _buildSystemPrompt(
          mood: mood,
          graciasBalance: graciasBalance,
          temaContext: null,
          memorySummaries: memorySummaries,
          isOpeningCheckIn: true,
        ),
        messages: const [
          AnthropicTurn(
            role: 'user',
            content:
                '(La persona acaba de abrir la conversación por primera vez hoy. Aún no ha escrito nada — '
                'genera solo tu saludo de apertura, siguiendo las instrucciones del sistema.)',
          ),
        ],
        maxTokens: 200,
      );
      if (reply.trim().isEmpty) {
        return const GuideResponse(text: '', usedFallback: true);
      }
      return GuideResponse(text: reply, usedFallback: false);
    } catch (e, st) {
      developer.log(
        'openingCheckIn: giving up silently',
        name: 'GuideService',
        error: e,
        stackTrace: st,
      );
      // No canned fallback here — an opening greeting is a nice-to-have,
      // not something the user is waiting on. HablarPage simply shows
      // nothing (the existing "Abre tu corazón" empty state) if this fails.
      return const GuideResponse(text: '', usedFallback: true);
    }
  }

  String _buildSystemPrompt({
    required String? mood,
    required int graciasBalance,
    String? temaContext,
    List<String> memorySummaries = const [],
    bool isOpeningCheckIn = false,
  }) {
    final buffer = StringBuffer(_kSystemPromptBase);
    if (temaContext != null) {
      buffer.write(
        '\n\nEsta conversación empezó desde el tema "$temaContext" en la pantalla de inicio. '
        'Mantén tus respuestas enfocadas en este tema mientras dure la conversación, '
        'salvo que la persona la lleve claramente hacia otro lugar.',
      );
    }
    if (mood != null) {
      buffer.write(
        '\n\nContexto inicial: en este momento la persona dice sentirse "$mood". '
        'Ten esto presente con delicadeza al responder.',
      );
    }
    if (memorySummaries.isNotEmpty) {
      buffer.write(
        '\n\nMEMORIA DE CONVERSACIONES ANTERIORES (contexto interno — nunca reveles que esto '
        'es un resumen guardado ni lo llames "memoria" o "registro"):\n',
      );
      for (final summary in memorySummaries) {
        buffer.write('- $summary\n');
      }
      buffer.write(
        'Puedes referenciar esto de forma natural (por ejemplo, "la última vez mencionaste que...") '
        'SOLO cuando sea genuinamente relevante para lo que la persona está diciendo ahora. '
        'Nunca lo menciones sin venir a cuento, y nunca en tu primer mensaje sin contexto.',
      );
    }
    if (isOpeningCheckIn) {
      buffer.write(
        '\n\nCHECK-IN DE APERTURA — es la primera vez que la persona abre esta conversación hoy '
        'y no hay ningún mensaje pendiente esperándola. Genera un saludo breve y cálido, adaptado '
        'a su estado de ánimo actual, como apertura orgánica de la conversación — nunca una lista '
        'de opciones ni una pregunta tipo encuesta clínica:\n'
        '- Ánimo de ansiedad o preocupación: invita a la calma sin minimizar lo que siente\n'
        '- Ánimo de gratitud: acompaña esa gratitud con calidez, sin desviar el tema\n'
        '- Ánimo de tristeza: acoge sin apurar, dale espacio\n'
        '- Paz u otros ánimos: un tono ligero y abierto, invitando a compartir lo que quiera\n'
        'Este es un saludo de apertura, no el momento de mencionar el plan mensual aunque las '
        'gracias estén bajas — eso puede esperar a que la conversación avance.',
      );
    }
    if (graciasBalance <= kLowGraciasThreshold) {
      buffer.write(
        '\n\nEsta persona tiene pocas gracias restantes. Si surge con naturalidad '
        'en la conversación, puedes mencionar el plan mensual — nunca lo fuerces '
        'ni lo repitas en cada respuesta.',
      );
    }
    return buffer.toString();
  }

  String _fallbackReply() {
    return 'Estoy aquí contigo, aunque en este momento no logro conectar con '
        'claridad. Respira hondo: "Cercano está Jehová a los quebrantados de '
        'corazón" (Salmos 34:18). Vuelve a escribirme en unos momentos y '
        'seguimos hablando.';
  }
}
