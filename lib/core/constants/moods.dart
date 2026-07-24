class Mood {
  final String emoji;
  final String label;

  const Mood({required this.emoji, required this.label});
}

/// Ported 1:1 from the reference `MOODS` array in `routes/home.tsx`.
const List<Mood> kMoods = [
  Mood(emoji: '😔', label: 'Triste'),
  Mood(emoji: '😰', label: 'Ansioso'),
  Mood(emoji: '😤', label: 'Frustrado'),
  Mood(emoji: '🙏', label: 'Agradecido'),
  Mood(emoji: '😊', label: 'En paz'),
  Mood(emoji: '😡', label: 'Enojado'),
  Mood(emoji: '💔', label: 'Corazón roto'),
  Mood(emoji: '😍', label: 'Enamorado'),
  Mood(emoji: '🙁', label: 'Solo'),
  Mood(emoji: '😕', label: 'Confundido'),
  Mood(emoji: '💪', label: 'Con fe'),
  Mood(emoji: '😴', label: 'Sin fuerzas'),
];

/// Maps each mood to the closest tag used in `assets/data/verses_es.json`'s
/// `temas` array, so a verse can be picked to match the mood — e.g. for the
/// onboarding widget preview (step 6).
const Map<String, String> kMoodToTema = {
  'Triste': 'duelo',
  'Ansioso': 'ansiedad',
  'Frustrado': 'miedo',
  'Agradecido': 'gratitud',
  'En paz': 'esperanza',
  'Enojado': 'perdon',
  'Corazón roto': 'sanidad',
  'Enamorado': 'amor',
  'Solo': 'soledad',
  'Confundido': 'proposito',
  'Con fe': 'fe',
  'Sin fuerzas': 'fuerza',
};

const Map<String, String> kMoodToSubtitle = {
  'Triste': 'Palabras para consolarte en este momento',
  'Ansioso': 'Palabras para calmar tu corazón hoy',
  'Frustrado': 'Palabras para encontrar paz hoy',
  'Agradecido': 'Palabras que celebran tu gratitud',
  'En paz': 'Palabras para nutrir tu paz interior',
  'Enojado': 'Palabras para soltar lo que te pesa',
  'Corazón roto': 'Palabras para sanar tu corazón',
  'Enamorado': 'Palabras sobre el amor que Dios te da',
  'Solo': 'Palabras para recordarte que no estás solo',
  'Confundido': 'Palabras para guiar tus pasos hoy',
  'Con fe': 'Palabras para fortalecer tu fe',
  'Sin fuerzas': 'Palabras para renovar tus fuerzas',
};
