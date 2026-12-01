import 'package:alalay/config/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _ratio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  // NF-05: caption and body text at least 7:1 against what it sits on.
  for (final (name, c) in [
    ('light', AlalayColors.light),
    ('dark', AlalayColors.dark),
  ]) {
    test('$name text tokens reach 7:1', () {
      final pairs = {
        'ink/background': (c.ink, c.background),
        'ink/card': (c.ink, c.card),
        'inkMuted/background': (c.inkMuted, c.background),
        'inkMuted/card': (c.inkMuted, c.card),
        'inkSubtle/background': (c.inkSubtle, c.background),
        'onAccentSoft/accentSoft': (c.onAccentSoft, c.accentSoft),
        'header white/gradient end': (
          AlalayTheme.onPrimary,
          c.headerGradientEnd,
        ),
        'onDarkMuted/gradient end': (c.onDarkMuted, c.headerGradientEnd),
      };
      for (final MapEntry(key: label, value: (fg, bg)) in pairs.entries) {
        expect(_ratio(fg, bg), greaterThanOrEqualTo(7), reason: label);
      }
    });

    test('$name status colours reach 4.5:1 for large text and icons', () {
      expect(_ratio(c.confirm, c.background), greaterThanOrEqualTo(4.5));
      expect(_ratio(c.danger, c.background), greaterThanOrEqualTo(4.5));
      expect(_ratio(c.warningInk, c.warningCard), greaterThanOrEqualTo(4.5));
    });
  }

  test('ink on yellow stays above 7:1 in both themes', () {
    expect(
      _ratio(AlalayTheme.onAccent, AlalayTheme.accent),
      greaterThanOrEqualTo(7),
    );
  });
}
