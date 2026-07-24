import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Serif styles for verses/headings (`.font-serif-verse` — Cormorant Garamond)
/// and sans styles for body copy (Inter), matching the reference app.
///
/// Sized up 20% and weight-floored versus the original design so body text
/// stays legible for the app's 40-60+ audience — every call site keeps
/// passing its original `fontSize`/`fontWeight`, scaling happens here once.
class AppTextStyles {
  AppTextStyles._();

  static const _sizeScale = 1.2;

  static FontWeight _atLeast(FontWeight weight, FontWeight min) {
    return weight.value >= min.value ? weight : min;
  }

  static TextStyle serif({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    FontStyle fontStyle = FontStyle.normal,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.cormorantGaramond(
      fontSize: fontSize * _sizeScale,
      fontWeight: _atLeast(fontWeight, FontWeight.w700),
      color: color ?? AppColors.foreground,
      fontStyle: fontStyle,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle sans({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    FontStyle fontStyle = FontStyle.normal,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize * _sizeScale,
      fontWeight: _atLeast(fontWeight, FontWeight.w500),
      color: color ?? AppColors.foreground,
      fontStyle: fontStyle,
      height: height,
      letterSpacing: letterSpacing,
    );
  }
}
