import 'package:flutter/material.dart';

class Tema {
  final String id;
  final String label;
  final IconData icon;
  final List<Color> gradient;
  final String imageUrl;

  const Tema({
    required this.id,
    required this.label,
    required this.icon,
    required this.gradient,
    required this.imageUrl,
  });
}

/// "Temas de hoy" — ported from `TEMAS_HOY` in `routes/home.tsx`, using
/// real Unsplash nature photos with each theme's gradient kept as the
/// fallback when offline or if a photo fails to load.
const List<Tema> kTemasHoy = [
  Tema(
    id: 'paz',
    label: 'Paz interior',
    icon: Icons.self_improvement,
    gradient: [Color(0xFF3E6B8A), Color(0xFF1A3A5C)],
    imageUrl: 'https://images.unsplash.com/photo-1470252649378-9c29740c9fa8?w=400',
  ),
  Tema(
    id: 'familia',
    label: 'Familia',
    icon: Icons.family_restroom,
    gradient: [Color(0xFFB08650), Color(0xFF7A5A32)],
    imageUrl: 'https://images.unsplash.com/photo-1500530855697-b586d89ba3ee?w=400',
  ),
  Tema(
    id: 'trabajo',
    label: 'Trabajo',
    icon: Icons.work_outline,
    gradient: [Color(0xFF5C7A63), Color(0xFF2E4A34)],
    imageUrl: 'https://images.unsplash.com/photo-1501854140801-50d01698950b?w=400',
  ),
  Tema(
    id: 'salud',
    label: 'Salud emocional',
    icon: Icons.favorite_border,
    gradient: [Color(0xFF8A5C6B), Color(0xFF4A2E38)],
    imageUrl: 'https://images.unsplash.com/photo-1495616811223-4d98c6e9c869?w=400',
  ),
  Tema(
    id: 'fe',
    label: 'Fe',
    icon: Icons.auto_awesome,
    gradient: [Color(0xFFC9A84C), Color(0xFF8A6E2E)],
    imageUrl: 'https://images.unsplash.com/photo-1519681393784-d120267933ba?w=400',
  ),
  Tema(
    id: 'relaciones',
    label: 'Relaciones',
    icon: Icons.people_outline,
    gradient: [Color(0xFF6B5C8A), Color(0xFF362E4A)],
    imageUrl: 'https://images.unsplash.com/photo-1490750967868-88aa4486c946?w=400',
  ),
];

/// Gracias cost to start a themed Hablar session from a "Temas de hoy" card.
const kTemaSessionGraciasCost = 2;

/// Opening message shown as "tu guía"'s first bubble when a themed Hablar
/// session starts (see `HablarPage(tema: ...)`) — not sent to the API, just
/// displayed locally so the session feels welcoming from the first frame.
const Map<String, String> kTemaWelcomeMessages = {
  'paz': 'Bienvenido a este espacio de paz interior. Respira hondo — cuéntame, ¿qué está agitando tu corazón hoy?',
  'familia': 'Hablemos de tu familia. Estoy aquí para escucharte y acompañarte en lo que estés viviendo con los tuyos.',
  'trabajo': 'Conversemos sobre tu trabajo. Cuéntame cómo te sientes con este momento laboral.',
  'salud': 'Este es un espacio para tu salud emocional. Tómate tu tiempo y cuéntame cómo te sientes por dentro.',
  'fe': 'Hablemos de tu fe. ¿Qué preguntas o inquietudes espirituales tienes hoy?',
  'relaciones': 'Conversemos sobre tus relaciones. Estoy aquí para escucharte con calma y sin juzgar.',
};
