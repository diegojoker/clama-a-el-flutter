import 'package:flutter/material.dart';

class ExplorarTema {
  final String id;
  final String label;
  final String emoji;
  final List<Color> gradient;

  const ExplorarTema({
    required this.id,
    required this.label,
    required this.emoji,
    required this.gradient,
  });
}

/// "Versículos por tema" grid on Explorar, ported from `TEMAS` in
/// `routes/explorar.tsx`. IDs match the `temas` tags in `verses_es.json`.
/// The reference uses Unsplash photos; replaced with brand-matched
/// gradients so the grid works fully offline.
const List<ExplorarTema> kExplorarTemas = [
  ExplorarTema(id: 'amor', label: 'Amor', emoji: '❤️', gradient: [Color(0xFF8A5C6B), Color(0xFF4A2E38)]),
  ExplorarTema(id: 'fe', label: 'Fe', emoji: '🙏', gradient: [Color(0xFFC9A84C), Color(0xFF8A6E2E)]),
  ExplorarTema(id: 'esperanza', label: 'Esperanza', emoji: '🌟', gradient: [Color(0xFF3E6B8A), Color(0xFF1A3A5C)]),
  ExplorarTema(id: 'ansiedad', label: 'Ansiedad', emoji: '😰', gradient: [Color(0xFF6B7A8A), Color(0xFF32404A)]),
  ExplorarTema(id: 'familia', label: 'Familia', emoji: '🏠', gradient: [Color(0xFFB08650), Color(0xFF7A5A32)]),
  ExplorarTema(id: 'matrimonio', label: 'Matrimonio', emoji: '💍', gradient: [Color(0xFFA8748A), Color(0xFF5C3A4E)]),
  ExplorarTema(id: 'duelo', label: 'Duelo', emoji: '🕊️', gradient: [Color(0xFF7A8A8A), Color(0xFF3A4646)]),
  ExplorarTema(id: 'soledad', label: 'Soledad', emoji: '👤', gradient: [Color(0xFF6B5C8A), Color(0xFF362E4A)]),
  ExplorarTema(id: 'perdon', label: 'Perdón', emoji: '🤝', gradient: [Color(0xFF5C7A63), Color(0xFF2E4A34)]),
  ExplorarTema(id: 'fuerza', label: 'Fuerza', emoji: '💪', gradient: [Color(0xFF9C5C3E), Color(0xFF5A2E1E)]),
  ExplorarTema(id: 'miedo', label: 'Miedo', emoji: '😨', gradient: [Color(0xFF4A4A5A), Color(0xFF22222E)]),
  ExplorarTema(id: 'gratitud', label: 'Gratitud', emoji: '🙌', gradient: [Color(0xFFC98A4C), Color(0xFF8A5A2E)]),
  ExplorarTema(id: 'proposito', label: 'Propósito', emoji: '🎯', gradient: [Color(0xFF3E8A78), Color(0xFF1E4A40)]),
  ExplorarTema(id: 'sanidad', label: 'Sanidad', emoji: '🏥', gradient: [Color(0xFF4C8AC9), Color(0xFF2E5A8A)]),
];
