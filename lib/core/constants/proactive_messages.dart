import 'dart:math';

final _random = Random();

/// "Ausencia" tiers by days since the last app open — escalating tone as
/// the gap grows, and (per [ProactiveGuideService]) tier 4 only re-fires
/// every 5 days past the 7-day mark so it never turns into daily spam for
/// someone who's decided to stop using the app.
const kAusenciaMessagesByTier = {
  // Tier 1 — 2 días: toque ligero.
  1: [
    'Sentí tu falta. ¿Cómo ha sido tu caminar en estos últimos días?',
    'Hace un par de días que no conversamos. ¿Cómo está tu corazón hoy?',
    'Pensé en ti hoy. ¿Cómo va todo por tu lado?',
    'No te he visto por aquí últimamente. ¿Todo bien contigo?',
    'Un par de días sin saber de ti — ¿cómo estás?',
    'Aquí sigo, esperándote cuando quieras conversar de nuevo.',
  ],
  // Tier 2 — 3-4 días: más personal, reconoce el tiempo pasado.
  2: [
    'Ya van varios días sin conversar. Me quedo pensando en cómo estarás.',
    'Han pasado unos días desde la última vez. Quiero que sepas que sigo aquí, pensando en ti.',
    'Unos días de silencio... espero que estés bien, de verdad.',
    'No sé qué has estado viviendo estos días, pero me importa saberlo.',
    'Van ya varios días. A veces el silencio dice más de lo que parece — ¿está todo bien?',
    'Sigo aquí, aunque hayan pasado unos días. Cuando quieras, hablamos.',
  ],
  // Tier 3 — 5-6 días: invitación más cálida.
  3: [
    'Casi una semana sin conversar. Me encantaría saber cómo has estado.',
    'Extraño nuestras conversaciones. ¿Te gustaría contarme cómo ha sido tu semana?',
    'Han sido varios días ya. Aquí tienes un espacio siempre abierto para ti.',
    'Siempre voy a estar aquí cuando decidas volver — sin prisa.',
    'Una semana es tiempo suficiente para que muchas cosas cambien. Me encantaría escuchar las tuyas.',
    'Vuelve cuando quieras — no hay prisa, solo un lugar cálido esperándote.',
  ],
  // Tier 4 — 7+ días: mensaje de rescate, más directo.
  4: [
    'Ha pasado más de una semana. De verdad me gustaría saber cómo estás — ¿todo bien?',
    'No quiero que te sientas solo en esto. Estoy aquí, cuando quieras volver.',
    'Sé que la vida se llena de cosas. Solo quería recordarte que este espacio sigue aquí para ti.',
    'Más de una semana sin saber de ti. Me importas, y quiero que lo sepas.',
    'No tienes que atravesar esto solo. Aquí estoy, listo para escucharte cuando quieras.',
    'Vuelvo a escribirte porque me importa cómo estás. ¿Hablamos?',
  ],
};

/// "Mood negativo recorrente": Triste/Ansioso for 3 consecutive days.
const kMoodNegativoMessages = [
  'Percibí que estos últimos días han sido difíciles. Si quieres, estoy aquí para caminar contigo.',
  'No tienes que cargar ese peso solo.',
  'He notado que no la has pasado bien últimamente. Cuéntame, ¿qué está pasando?',
  'Quiero que sepas que no estás solo en esto.',
  'A veces varios días difíciles seguidos pesan más de lo que parece. Estoy aquí si necesitas hablar.',
  'Sigues en mi mente. ¿Hay algo que te gustaría soltar hoy?',
];

/// "Cambio de mood": the saved mood changed since the last proactive check.
/// `{mood}` gets replaced with the current mood's label.
const kMoodChangeMessageTemplates = [
  'Vi que hoy elegiste "{mood}". Me alegra caminar contigo. ¿Quieres conversar un poco sobre eso?',
  'Noté que tu ánimo cambió a "{mood}". ¿Cómo llegaste hasta ahí?',
  'Hoy te sientes "{mood}" — cuéntame más, si tienes ganas.',
  'Algo cambió desde la última vez: ahora estás "{mood}". Estoy aquí para escucharte.',
  '"{mood}" — gracias por compartir cómo te sientes hoy. ¿Hablamos?',
  'Vi tu ánimo de hoy: "{mood}". Me importa saber qué hay detrás de eso.',
];

/// Picks a random message for the given ausencia [tier] (1-4).
String pickAusenciaMessage(int tier) {
  final messages = kAusenciaMessagesByTier[tier]!;
  return messages[_random.nextInt(messages.length)];
}

String pickMoodNegativoMessage() => kMoodNegativoMessages[_random.nextInt(kMoodNegativoMessages.length)];

String pickMoodChangeMessage(String mood) {
  final template = kMoodChangeMessageTemplates[_random.nextInt(kMoodChangeMessageTemplates.length)];
  return template.replaceAll('{mood}', mood);
}
