import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';
import 'alalay_icons.dart';

/// A yes/no question pinned above scrolling content, so it stays in view
/// wherever the senior scrolled. The "Oo" and "Hindi" buttons are always
/// visible; only a long question scrolls inside its own capped area (the
/// same words are also in the caption and spoken aloud).
class PinnedConfirm extends StatelessWidget {
  const PinnedConfirm({
    super.key,
    required this.question,
    required this.onYes,
    required this.onNo,
  });

  final String question;
  final VoidCallback onYes;
  final VoidCallback onNo;

  @override
  Widget build(BuildContext context) {
    final questionHeight = MediaQuery.sizeOf(context).height * 0.22;
    return Material(
      elevation: AlalayTheme.elevationRaised,
      color: context.colors.background,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AlalayTheme.space12,
          AlalayTheme.space12,
          AlalayTheme.space12,
          AlalayTheme.space12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: questionHeight),
              child: SingleChildScrollView(
                child: Text(
                  question,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            const SizedBox(height: AlalayTheme.space12),
            _AnswerButtons(onYes: onYes, onNo: onNo),
          ],
        ),
      ),
    );
  }
}

/// The repeat-back question with large "Oo" and "Hindi" buttons.
/// Nothing changes until "Oo" is pressed. Beige card, yellow "Oo" pill and
/// an outlined "Hindi" pill, as in the design refs (LaiAsk, FamilyMedOffer).
class ConfirmCard extends StatelessWidget {
  const ConfirmCard({
    super.key,
    required this.question,
    required this.onYes,
    required this.onNo,
  });

  final String question;
  final VoidCallback onYes;
  final VoidCallback onNo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AlalayTheme.space16),
      decoration: BoxDecoration(
        color: context.colors.card,
        border: Border.all(
          color: AlalayTheme.accent,
          width: AlalayTheme.borderStrong,
        ),
        borderRadius: BorderRadius.circular(AlalayTheme.radiusListCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(question, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AlalayTheme.space16),
          _AnswerButtons(onYes: onYes, onNo: onNo),
        ],
      ),
    );
  }
}

/// A [ConfirmCard] centered over the whole screen on a dark scrim, for a
/// warning that must be answered before anything else. Put it last in a [Stack] that covers the screen. Taps on the scrim
/// do nothing: only "Oo" or "Hindi" closes it. A question too tall for the
/// screen (large text) scrolls inside the overlay.
class ConfirmOverlay extends StatelessWidget {
  const ConfirmOverlay({
    super.key,
    required this.question,
    required this.onYes,
    required this.onNo,
  });

  final String question;
  final VoidCallback onYes;
  final VoidCallback onNo;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      // Screen readers see only the question while it is open.
      child: BlockSemantics(
        child: ColoredBox(
          color: AlalayTheme.scrim,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AlalayTheme.gutter),
                child: ConfirmCard(
                  question: question,
                  onYes: onYes,
                  onNo: onNo,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Oo" and "Hindi" side by side so both answers stay in view; each label has
/// a check or cross icon, so meaning never rests on colour alone.
class _AnswerButtons extends StatelessWidget {
  const _AnswerButtons({required this.onYes, required this.onNo});

  final VoidCallback onYes;
  final VoidCallback onNo;

  @override
  Widget build(BuildContext context) {
    const pad = EdgeInsets.symmetric(horizontal: AlalayTheme.space8);
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(padding: pad),
            onPressed: onYes,
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AlalayIcon(AlalayGlyph.check),
                  SizedBox(width: AlalayTheme.space8),
                  Text(StringsFil.oo),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AlalayTheme.space12),
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(padding: pad),
            onPressed: onNo,
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AlalayIcon(AlalayGlyph.close),
                  SizedBox(width: AlalayTheme.space8),
                  Text(StringsFil.hindi),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "Oo" and "Hindi" stacked full width, inside the chat column (LaiAsk).
/// Each label keeps its check or cross icon, so meaning never rests on colour.
class StackedAnswers extends StatelessWidget {
  const StackedAnswers({
    super.key,
    required this.onYes,
    required this.onNo,
    this.indent = 0,
  });

  final VoidCallback onYes;
  final VoidCallback onNo;

  /// Left inset that lines the answers up with Lai's bubble (LaiAsk).
  final double indent;

  @override
  Widget build(BuildContext context) {
    // In the chat the answers are a little shorter than page buttons; they
    // stay above the 48 dp minimum tap size.
    final size = indent > 0
        ? const WidgetStatePropertyAll(
            Size.fromHeight(AlalayTheme.answerHeight),
          )
        : null;
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            onPressed: onYes,
            style: ButtonStyle(minimumSize: size),
            icon: const AlalayIcon(AlalayGlyph.check, size: 20),
            label: const Text(StringsFil.oo),
          ),
          const SizedBox(height: AlalayTheme.space12),
          OutlinedButton(
            onPressed: onNo,
            style: ButtonStyle(minimumSize: size),
            child: const Text(StringsFil.hindi),
          ),
        ],
      ),
    );
  }
}
