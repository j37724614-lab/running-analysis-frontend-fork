import 'package:flutter/material.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

/// Colours of the long-jump cards.
abstract final class LongJumpColors {
  static const ink = Color(0xFF111827);
  static const ink2 = Color(0xFF4B5563);
  static const muted = Color(0xFF9CA3AF);
  static const line = Color(0xFFE5E7EB);
  static const tile = Color(0xFFF8FAFC);
  static const good = Color(0xFF15803D);
  static const warn = Color(0xFFB45309);
  static const bad = Color(0xFFB91C1C);
  static const runway = Color(0xFFE8B4A0);
  static const sand = Color(0xFFF1E3C4);
  static const landing = Color(0xFF1D4ED8);
}

const tabularDigits = [FontFeature.tabularFigures()];

// Numbers as the cards show them; a dash for one that was not measured.

String twoDecimals(double? v) => v == null ? '—' : v.toStringAsFixed(2);

/// When an event happened.
String shownTime(LongJumpEvent event) => '${event.timeS.toStringAsFixed(2)} s';

String shownMetres(double? m) => m == null ? '—' : '${m.toStringAsFixed(2)} m';

/// Without the sign: see [shownSignedCm].
String shownCm(double m) => '${(m.abs() * 100).round()} cm';

/// How far past (negative) or behind the take-off line.
String shownSignedCm(AppLocalizations l10n, double m) =>
    m < 0 ? l10n.reviewPastBy(shownCm(m)) : l10n.reviewBehindBy(shownCm(m));
