import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';

/// What the senior said, as a yellow bubble on the right (Lai, BasahinAsk).
class UserBubble extends StatelessWidget {
  const UserBubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(AlalayTheme.radiusListCard);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(left: AlalayTheme.gutterWide * 2),
        padding: const EdgeInsets.all(AlalayTheme.space16),
        decoration: const BoxDecoration(
          color: AlalayTheme.accent,
          borderRadius: BorderRadius.only(
            topLeft: r,
            topRight: r,
            bottomLeft: r,
            bottomRight: Radius.circular(AlalayTheme.space4),
          ),
        ),
        child: Semantics(
          label: StringsFil.narinigKoPo,
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
    );
  }
}

/// Small yellow disc beside Lai's replies. Decorative.
class LaiAvatar extends StatelessWidget {
  const LaiAvatar({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: AlalayTheme.headerBar * 0.75,
      height: AlalayTheme.headerBar * 0.75,
      decoration: const BoxDecoration(
        color: AlalayTheme.accent,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.graphic_eq, size: 20, color: AlalayTheme.ink),
    ),
  );
}
