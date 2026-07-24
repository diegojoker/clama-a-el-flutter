import 'package:flutter/material.dart';
import '../models/widget_theme.dart';

/// The single source of truth for every widget theme offered in the Widget
/// Store — grid, phone mockup, share flow, and the category/seasonal/
/// achievement filters on [WidgetStorePage] all read from this one list.
/// Adding a new theme (a new collection entry, a seasonal drop, an
/// achievement unlock) means adding one [WidgetTheme] here; no other file
/// needs a structural change; `theme_background_renderer_test.dart` already
/// iterates this whole list, so a misconfigured new entry fails a test
/// instead of only showing up on a device.
const _gold = Color(0xFFC9A84C);

const kWidgetThemes = [
  WidgetTheme(
    id: 'clasico',
    name: 'Clásico',
    cost: 0,
    gradient: [Color(0xFF1A3A5C), Color(0xFF1A3A5C)],
    textColor: Colors.white,
    referenceColor: _gold,
    sortOrder: 0,
  ),
  WidgetTheme(
    id: 'cielo_nocturno',
    name: 'Cielo Nocturno',
    cost: 10,
    gradient: [Color(0xFF0D1B2A), Color(0xFF0D1B2A)],
    textColor: Colors.white,
    referenceColor: _gold,
    sortOrder: 1,
  ),
  WidgetTheme(
    id: 'amanecer',
    name: 'Amanecer',
    cost: 15,
    gradient: [Color(0xFFF4A261), Color(0xFFE76F51)],
    textColor: Colors.white,
    referenceColor: Colors.white,
    sortOrder: 2,
  ),
  WidgetTheme(
    id: 'acuarela',
    name: 'Acuarela',
    cost: 20,
    gradient: [Color(0xFFE8D5B7), Color(0xFFE8D5B7)],
    textColor: Color(0xFF4A3624),
    referenceColor: Color(0xFF4A3624),
    sortOrder: 3,
  ),
  WidgetTheme(
    id: 'dorado_sagrado',
    name: 'Dorado Sagrado',
    cost: 25,
    gradient: [Color(0xFF1A3A5C), Color(0xFF1A3A5C)],
    textColor: _gold,
    referenceColor: _gold,
    hasGoldBorder: true,
    sortOrder: 4,
  ),
  WidgetTheme(
    id: 'minimalista',
    name: 'Minimalista',
    cost: 10,
    gradient: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
    textColor: Color(0xFF2C1810),
    referenceColor: Color(0xFF2C1810),
    sortOrder: 5,
  ),
  WidgetTheme(
    id: 'transparente',
    name: 'Transparente',
    cost: 20,
    gradient: [Colors.transparent, Colors.transparent],
    textColor: Colors.white,
    referenceColor: Colors.white,
    isTransparent: true,
    isNew: true,
    sortOrder: 6,
  ),
  WidgetTheme(
    id: 'jardin',
    name: 'Jardín',
    cost: 15,
    gradient: [Color(0xFF8BC34A), Color(0xFF33691E)],
    textColor: Colors.white,
    referenceColor: Colors.white,
    previewImageUrl: 'https://images.unsplash.com/photo-1518495973542-4542c06a5843?w=200',
    sortOrder: 7,
  ),
  WidgetTheme(
    id: 'amanecer_dorado',
    name: 'Amanecer Dorado',
    cost: 20,
    gradient: [Color(0xFFFFD54F), Color(0xFFFF8F00)],
    textColor: Colors.white,
    referenceColor: Colors.white,
    previewImageUrl: 'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?w=200',
    sortOrder: 8,
  ),
  WidgetTheme(
    id: 'mar_en_calma',
    name: 'Mar en Calma',
    cost: 15,
    gradient: [Color(0xFF81D4FA), Color(0xFF01579B)],
    textColor: Colors.white,
    referenceColor: Colors.white,
    previewImageUrl: 'https://images.unsplash.com/photo-1505118380757-91f5f5632de0?w=200',
    sortOrder: 9,
  ),
];
