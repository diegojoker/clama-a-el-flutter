class Tradition {
  final String id;
  final String emoji;
  final String label;

  const Tradition({required this.id, required this.emoji, required this.label});
}

/// Christian tradition options for Onboarding step 4, ported from
/// `TRADITIONS` in `routes/onboarding.tsx`.
const List<Tradition> kTraditions = [
  Tradition(id: 'catolico', emoji: '✝️', label: 'Católico'),
  Tradition(id: 'evangelico', emoji: '📖', label: 'Evangélico'),
  Tradition(id: 'cristiano', emoji: '🕊️', label: 'Cristiano'),
  Tradition(id: 'explorando', emoji: '🌱', label: 'Estoy explorando'),
];
