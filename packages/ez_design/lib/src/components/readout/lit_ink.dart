import 'package:flutter/painting.dart';

/// Свечение вакуумного табло старых калькуляторов.
abstract final class LitInk {
  /// Раскалённая середина знака.
  static const core = Color(0xFF8CFFE9);

  /// Сам люминофор.
  static const body = Color(0xFF2FF0CC);

  /// Ореол, который знак бросает на стекло.
  static const halo = Color(0xFF00C9A4);

  /// Буквы и знаки, которых нет среди сегментов цифры.
  static const text = TextStyle(
    color: Color(0xFF6BFBE0),
    fontWeight: FontWeight.w600,
    shadows: [
      Shadow(color: halo, blurRadius: 3),
      Shadow(color: Color(0x9900C9A4), blurRadius: 10),
    ],
  );
}
