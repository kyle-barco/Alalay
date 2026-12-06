import 'package:flutter/material.dart';

import '../../../config/theme.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/alalay_icons.dart';
import '../../widgets/option_tile.dart';

/// Pieces shared by the Setup steps and the Home setup-task screens.

/// "8:00 ng umaga".
String spokenClock(int hour, int minute) =>
    ReplyTemplates.clockPhrase(DateTime(2000, 1, 1, hour, minute));

/// [style] without its colour, so a choice card can colour it (ink on the
/// yellow selected card in both themes).
TextStyle plainStyle(TextStyle? style) => TextStyle(
  fontSize: style?.fontSize,
  fontWeight: style?.fontWeight,
  height: style?.height,
);

/// A large choice card with a check mark when selected (never colour only).
class SetupChoiceCard extends StatelessWidget {
  const SetupChoiceCard({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    required this.semanticLabel,
    this.subtitle,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final String semanticLabel;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: OptionTile(
        selected: selected,
        onTap: onTap,
        subtitle: subtitle,
        child: child,
      ),
    );
  }
}

/// A green check and a sentence, e.g. "Naitala ko na po ang PIN."
class SavedRow extends StatelessWidget {
  const SavedRow({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AlalayTheme.space8),
      child: Row(
        children: [
          AlalayIcon(
            AlalayGlyph.check,
            color: context.colors.confirm,
            size: 32,
          ),
          const SizedBox(width: AlalayTheme.space12),
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}

class StatusRow extends StatelessWidget {
  const StatusRow({super.key, required this.label, required this.value});

  final String label;
  final bool? value;

  @override
  Widget build(BuildContext context) {
    final (icon, word, color) = switch (value) {
      true => (AlalayGlyph.check, StringsFil.meron, context.colors.confirm),
      false => (AlalayGlyph.close, StringsFil.wala, context.colors.danger),
      null => (
        AlalayGlyph.info,
        StringsFil.hindiPaAlam,
        context.colors.outline,
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AlalayTheme.space8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AlalayIcon(icon, color: color, size: 32),
          const SizedBox(width: AlalayTheme.space12),
          Expanded(
            child: Text(
              '$label: $word',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}
