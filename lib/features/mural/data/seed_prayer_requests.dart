/// An inclusive `[min, max]` a seed petition's reaction/prayer count is
/// randomized within — once, on first install (see `MuralRepository`). The
/// resolved number is then persisted and never re-rolled, so it varies
/// between installs but stays fixed across app opens on the same device.
class SeedReactionRange {
  final int min;
  final int max;

  const SeedReactionRange(this.min, this.max);
}

/// One bundled demo petition for the Mural — resolved into a real
/// `MuralPost` (with `isSeedContent: true`) by `MuralRepository` the first
/// time the feed loads, at which point [reactionRanges] and [prayRange] each
/// get rolled to a single fixed number.
class SeedPrayerRequest {
  final String id;

  /// `null` renders as "Anónimo", same as a real anonymous petition.
  final String? authorName;
  final String category;
  final String mood;
  final String content;

  /// How long before "now" (at first-seed time) this petition was posted —
  /// spread from 2 hours to 3 weeks across the whole set so the feed looks
  /// like an active community with a real history, not everything dropped
  /// at once.
  final Duration agoAgo;
  final SeedReactionRange prayRange;
  final Map<String, SeedReactionRange> reactionRanges;

  const SeedPrayerRequest({
    required this.id,
    required this.category,
    required this.mood,
    required this.content,
    required this.agoAgo,
    required this.prayRange,
    required this.reactionRanges,
    this.authorName,
  });
}

// Engagement scales with age — a 2-hour-old petition hasn't had time to
// accumulate what a 3-week-old one has. Five rough tiers from "just
// posted" to "posted weeks ago", each a plausible range rather than a
// single number.
const _tierA = <String, SeedReactionRange>{
  '🙏': SeedReactionRange(1, 8),
  '❤️': SeedReactionRange(0, 4),
  '✨': SeedReactionRange(0, 3),
};
const _tierB = <String, SeedReactionRange>{
  '🙏': SeedReactionRange(4, 14),
  '❤️': SeedReactionRange(2, 8),
  '✨': SeedReactionRange(1, 5),
};
const _tierC = <String, SeedReactionRange>{
  '🙏': SeedReactionRange(8, 20),
  '❤️': SeedReactionRange(4, 12),
  '✨': SeedReactionRange(2, 8),
};
const _tierD = <String, SeedReactionRange>{
  '🙏': SeedReactionRange(14, 28),
  '❤️': SeedReactionRange(8, 16),
  '✨': SeedReactionRange(4, 10),
};
const _tierE = <String, SeedReactionRange>{
  '🙏': SeedReactionRange(20, 35),
  '❤️': SeedReactionRange(12, 20),
  '✨': SeedReactionRange(6, 12),
};

const _prayA = SeedReactionRange(0, 4);
const _prayB = SeedReactionRange(2, 8);
const _prayC = SeedReactionRange(5, 12);
const _prayD = SeedReactionRange(10, 18);
const _prayE = SeedReactionRange(14, 25);

/// The 30 bundled demo petitions — the only place this content is defined.
/// `MuralRepository` resolves this list into real posts on first load.
const kSeedPrayerRequests = <SeedPrayerRequest>[
  // Salud
  SeedPrayerRequest(
    id: 'seed-salud-1',
    authorName: 'Ana M.',
    category: 'Salud',
    mood: 'Ansiosa',
    content: 'Mi mamá entra a cirugía la próxima semana. Pido fuerza para ella y paz para toda la familia.',
    agoAgo: Duration(hours: 2),
    reactionRanges: _tierA,
    prayRange: _prayA,
  ),
  SeedPrayerRequest(
    id: 'seed-salud-2',
    category: 'Salud',
    mood: 'Preocupado',
    content: 'Los resultados de mis exámenes llegan mañana. Solo pido calma para recibir lo que sea.',
    agoAgo: Duration(hours: 6),
    reactionRanges: _tierA,
    prayRange: _prayA,
  ),
  SeedPrayerRequest(
    id: 'seed-salud-3',
    authorName: 'Roberto S.',
    category: 'Salud',
    mood: 'Esperanzado',
    content: 'Mi papá lleva tres meses en rehabilitación después del accidente. Cada día es una batalla, pero seguimos con fe.',
    agoAgo: Duration(days: 1, hours: 4),
    reactionRanges: _tierB,
    prayRange: _prayB,
  ),
  SeedPrayerRequest(
    id: 'seed-salud-4',
    authorName: 'Lucía F.',
    category: 'Salud',
    mood: 'Triste',
    content: 'Mi abuela ya no me reconoce algunos días. Pido paz para ella y fuerza para toda la familia.',
    agoAgo: Duration(days: 2, hours: 10),
    reactionRanges: _tierC,
    prayRange: _prayC,
  ),
  SeedPrayerRequest(
    id: 'seed-salud-5',
    category: 'Salud',
    mood: 'Preocupado',
    content: 'Pido oración por mi hijo, tiene una cita médica importante esta semana.',
    agoAgo: Duration(days: 4),
    reactionRanges: _tierC,
    prayRange: _prayC,
  ),
  SeedPrayerRequest(
    id: 'seed-salud-6',
    authorName: 'Camila R.',
    category: 'Salud',
    mood: 'Agradecida',
    content: 'Gracias a Dios los resultados salieron bien. Quería compartirlo con esta comunidad que oró conmigo.',
    agoAgo: Duration(days: 9),
    reactionRanges: _tierD,
    prayRange: _prayD,
  ),

  // Familia
  SeedPrayerRequest(
    id: 'seed-familia-1',
    authorName: 'José L.',
    category: 'Familia',
    mood: 'Triste',
    content: 'Llevo meses sin hablar con mi hermano. Pido que Dios abra un camino para reconciliarnos.',
    agoAgo: Duration(hours: 5),
    reactionRanges: _tierA,
    prayRange: _prayA,
  ),
  SeedPrayerRequest(
    id: 'seed-familia-2',
    category: 'Familia',
    mood: 'Ansiosa',
    content: 'Mi esposo y yo estamos pasando por un momento difícil. Pido sabiduría para los dos.',
    agoAgo: Duration(days: 1),
    reactionRanges: _tierB,
    prayRange: _prayB,
  ),
  SeedPrayerRequest(
    id: 'seed-familia-3',
    authorName: 'Patricia G.',
    category: 'Familia',
    mood: 'Esperanzado',
    content: 'Mi hija se muda a otra ciudad la próxima semana. Pido protección en su nuevo camino.',
    agoAgo: Duration(days: 2),
    reactionRanges: _tierC,
    prayRange: _prayC,
  ),
  SeedPrayerRequest(
    id: 'seed-familia-4',
    authorName: 'Miguel A.',
    category: 'Familia',
    mood: 'Preocupado',
    content: 'Pido oración por mi familia, estamos pasando por dificultades económicas fuertes.',
    agoAgo: Duration(days: 3, hours: 12),
    reactionRanges: _tierC,
    prayRange: _prayC,
  ),
  SeedPrayerRequest(
    id: 'seed-familia-5',
    authorName: 'Valentina P.',
    category: 'Familia',
    mood: 'En paz',
    content: 'Después de mucho orar, mi familia volvió a reunirse en Navidad después de años separados. Gracias, Señor.',
    agoAgo: Duration(days: 12),
    reactionRanges: _tierE,
    prayRange: _prayE,
  ),
  SeedPrayerRequest(
    id: 'seed-familia-6',
    category: 'Familia',
    mood: 'Triste',
    content: 'Perdí a mi padre hace un mes. Pido consuelo para mí y mi familia en este duelo.',
    agoAgo: Duration(days: 6),
    reactionRanges: _tierD,
    prayRange: _prayD,
  ),

  // Trabajo
  SeedPrayerRequest(
    id: 'seed-trabajo-1',
    authorName: 'Fernando C.',
    category: 'Trabajo',
    mood: 'Ansiosa',
    content: 'Mañana tengo una entrevista muy importante. Pido paz y las palabras correctas.',
    agoAgo: Duration(hours: 3),
    reactionRanges: _tierA,
    prayRange: _prayA,
  ),
  SeedPrayerRequest(
    id: 'seed-trabajo-2',
    category: 'Trabajo',
    mood: 'Preocupado',
    content: 'Llevo seis meses buscando trabajo. Empiezo a perder la esperanza, pido fuerza para no rendirme.',
    agoAgo: Duration(days: 1, hours: 8),
    reactionRanges: _tierB,
    prayRange: _prayB,
  ),
  SeedPrayerRequest(
    id: 'seed-trabajo-3',
    authorName: 'Sofía D.',
    category: 'Trabajo',
    mood: 'Esperanzado',
    content: 'Estoy por emprender mi propio negocio. Pido sabiduría y protección en este paso de fe.',
    agoAgo: Duration(days: 2, hours: 20),
    reactionRanges: _tierC,
    prayRange: _prayC,
  ),
  SeedPrayerRequest(
    id: 'seed-trabajo-4',
    authorName: 'Andrés T.',
    category: 'Trabajo',
    mood: 'Triste',
    content: 'Perdí mi empleo esta semana después de diez años en la misma empresa. Pido dirección para lo que sigue.',
    agoAgo: Duration(days: 5),
    reactionRanges: _tierD,
    prayRange: _prayD,
  ),
  SeedPrayerRequest(
    id: 'seed-trabajo-5',
    authorName: 'Marta V.',
    category: 'Trabajo',
    mood: 'Agradecida',
    content: 'Después de orar por meses, conseguí el trabajo que tanto pedí. Gracias a todos los que oraron conmigo.',
    agoAgo: Duration(days: 15),
    reactionRanges: _tierE,
    prayRange: _prayE,
  ),
  SeedPrayerRequest(
    id: 'seed-trabajo-6',
    category: 'Trabajo',
    mood: 'Preocupado',
    content: 'Pido sabiduría para una decisión difícil en mi trabajo esta semana.',
    agoAgo: Duration(days: 7),
    reactionRanges: _tierD,
    prayRange: _prayD,
  ),

  // Fe
  SeedPrayerRequest(
    id: 'seed-fe-1',
    authorName: 'Javier N.',
    category: 'Fe',
    mood: 'En paz',
    content: 'Pido crecer más en mi fe cada día y aprender a confiar más en los tiempos de Dios.',
    agoAgo: Duration(hours: 8),
    reactionRanges: _tierA,
    prayRange: _prayA,
  ),
  SeedPrayerRequest(
    id: 'seed-fe-2',
    category: 'Fe',
    mood: 'Ansiosa',
    content: 'Siento que mi fe se debilitó últimamente. Pido que Dios renueve mi corazón.',
    agoAgo: Duration(days: 1, hours: 15),
    reactionRanges: _tierB,
    prayRange: _prayB,
  ),
  SeedPrayerRequest(
    id: 'seed-fe-3',
    authorName: 'Rosa H.',
    category: 'Fe',
    mood: 'Esperanzado',
    content: 'Pido discernimiento para tomar una decisión importante que cambiará mi camino.',
    agoAgo: Duration(days: 3),
    reactionRanges: _tierC,
    prayRange: _prayC,
  ),
  SeedPrayerRequest(
    id: 'seed-fe-4',
    authorName: 'Carlos E.',
    category: 'Fe',
    mood: 'En paz',
    content: 'Quiero agradecer por la paz que he sentido esta semana, a pesar de las dificultades.',
    agoAgo: Duration(days: 4, hours: 6),
    reactionRanges: _tierC,
    prayRange: _prayC,
  ),
  SeedPrayerRequest(
    id: 'seed-fe-5',
    category: 'Fe',
    mood: 'Preocupado',
    content: 'Pido fortaleza espiritual, siento que estoy pasando por un desierto en mi caminar con Dios.',
    agoAgo: Duration(days: 10),
    reactionRanges: _tierE,
    prayRange: _prayE,
  ),
  SeedPrayerRequest(
    id: 'seed-fe-6',
    authorName: 'Isabel Q.',
    category: 'Fe',
    mood: 'Agradecida',
    content: 'Gracias por esta comunidad. Orar por otros también me ayuda a mí.',
    agoAgo: Duration(days: 18),
    reactionRanges: _tierE,
    prayRange: _prayE,
  ),

  // Otro
  SeedPrayerRequest(
    id: 'seed-otro-1',
    authorName: 'Daniela B.',
    category: 'Otro',
    mood: 'Ansiosa',
    content: 'Estoy por mudarme a otro país. Pido protección y paz para este nuevo comienzo.',
    agoAgo: Duration(hours: 4),
    reactionRanges: _tierA,
    prayRange: _prayA,
  ),
  SeedPrayerRequest(
    id: 'seed-otro-2',
    category: 'Otro',
    mood: 'Triste',
    content: 'Terminé una relación importante esta semana. Pido sanidad para mi corazón.',
    agoAgo: Duration(days: 1, hours: 20),
    reactionRanges: _tierB,
    prayRange: _prayB,
  ),
  SeedPrayerRequest(
    id: 'seed-otro-3',
    authorName: 'Ricardo M.',
    category: 'Otro',
    mood: 'Esperanzado',
    content: 'Pido protección para mi viaje la próxima semana, será un camino largo.',
    agoAgo: Duration(days: 3, hours: 8),
    reactionRanges: _tierC,
    prayRange: _prayC,
  ),
  SeedPrayerRequest(
    id: 'seed-otro-4',
    category: 'Otro',
    mood: 'Preocupado',
    content: 'Pido oración por un amigo que está pasando por un momento muy difícil.',
    agoAgo: Duration(days: 6, hours: 12),
    reactionRanges: _tierD,
    prayRange: _prayD,
  ),
  SeedPrayerRequest(
    id: 'seed-otro-5',
    authorName: 'Elena W.',
    category: 'Otro',
    mood: 'En paz',
    content: 'Pido sabiduría para tomar la mejor decisión sobre dónde estudiar el próximo año.',
    agoAgo: Duration(days: 11),
    reactionRanges: _tierE,
    prayRange: _prayE,
  ),
  SeedPrayerRequest(
    id: 'seed-otro-6',
    category: 'Otro',
    mood: 'Agradecida',
    content: 'Simplemente quiero agradecer por este espacio y por las personas que oran unas por otras sin conocerse.',
    agoAgo: Duration(days: 21),
    reactionRanges: _tierE,
    prayRange: _prayE,
  ),
];
