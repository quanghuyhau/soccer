import 'package:flutter/material.dart';

/// Color tokens and compact formatters for the dark stock-exchange price board.
class PriceBoardPalette {
  const PriceBoardPalette._();

  static const Color background = Color(0xFF000000);
  static const Color surface = Color(0xFF101216);
  static const Color headerBg = Color(0xFF23262E);
  static const Color matchColumnBg = Color(0xFF151820);
  static const Color gridBorder = Color(0xFF232730);

  static const Color greenText = Color(0xFF00E676);
  static const Color redText = Color(0xFFFF3D3D);
  static const Color yellowText = Color(0xFFFFD600);
  static const Color cyanText = Color(0xFF29B6F6);
  static const Color mutedText = Color(0xFF9EA6B2);

  static const Color greenBadge = Color(0xFF007A1C);
  static const Color redBadge = Color(0xFFB80000);
  static const Color yellowBadge = Color(0xFFB58900);

  static const Color activeTabBlue = Color(0xFF0288D1);
  static const Color inactiveTabBg = Color(0xFF1C1F26);
  static const Color inactiveTabText = Color(0xFFE0A838);

  static Color statusColorForChange(double changePercent) {
    if (changePercent > 0.01) return greenText;
    if (changePercent < -0.01) return redText;
    return yellowText;
  }

  static Color badgeColorForChange(double changePercent) {
    if (changePercent > 0.01) return greenBadge;
    if (changePercent < -0.01) return redBadge;
    return yellowBadge;
  }

  static Color priceColorAgainstOpen(double price, double openPrice) {
    if (openPrice == 0) return yellowText;
    final diff = ((price - openPrice) / openPrice) * 100;
    return statusColorForChange(diff);
  }

  static String formatPrice(double value) {
    if (value == 0) return '-';
    if (value >= 1000) return value.toStringAsFixed(2);
    if (value >= 10) return value.toStringAsFixed(2);
    if (value >= 1) return value.toStringAsFixed(3);
    if (value >= 0.01) return value.toStringAsFixed(4);
    return value.toStringAsFixed(6);
  }

  static String formatSignedChange(double value) {
    final prefix = value > 0 ? '+' : '';
    final abs = value.abs();
    if (abs >= 100) return '$prefix${value.toStringAsFixed(1)}';
    if (abs >= 1) return '$prefix${value.toStringAsFixed(2)}';
    if (abs >= 0.01) return '$prefix${value.toStringAsFixed(3)}';
    return '$prefix${value.toStringAsFixed(5)}';
  }

  static String formatVolume(double value) {
    if (value == 0) return '-';
    if (value >= 1e9) return '${(value / 1e9).toStringAsFixed(2)}B';
    if (value >= 1e6) return '${(value / 1e6).toStringAsFixed(2)}M';
    if (value >= 1e3) return '${(value / 1e3).toStringAsFixed(1)}K';
    if (value >= 10) return value.toStringAsFixed(1);
    return value.toStringAsFixed(2);
  }
}
