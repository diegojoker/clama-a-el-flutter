import 'package:flutter/material.dart';

class MuralCategory {
  final String label;
  final IconData icon;

  const MuralCategory({required this.label, required this.icon});
}

/// Petition categories for the Mural de Oración, per the product spec.
const List<MuralCategory> kMuralCategories = [
  MuralCategory(label: 'Salud', icon: Icons.favorite_outline),
  MuralCategory(label: 'Familia', icon: Icons.family_restroom_outlined),
  MuralCategory(label: 'Trabajo', icon: Icons.work_outline),
  MuralCategory(label: 'Fe', icon: Icons.auto_awesome_outlined),
  MuralCategory(label: 'Otro', icon: Icons.more_horiz),
];
