import 'package:flutter/material.dart';

import '../../config/theme.dart';

/// Document text in large print, one block per line. The line being read
/// gets a pale highlight and a side bar; the word being spoken gets a strong
/// highlight and an underline, so the highlight never relies on colour
/// alone. Line-level highlighting is the fallback when the voice sends no
/// word progress.
class HighlightedText extends StatefulWidget {
  const HighlightedText({
    super.key,
    required this.lines,
    this.readingLine,
    this.wordStart,
    this.wordEnd,
  });

  final List<String> lines;
  final int? readingLine;
  final int? wordStart;
  final int? wordEnd;

  @override
  State<HighlightedText> createState() => _HighlightedTextState();
}

class _HighlightedTextState extends State<HighlightedText> {
  final Map<int, GlobalKey> _keys = {};

  @override
  void didUpdateWidget(HighlightedText old) {
    super.didUpdateWidget(old);
    final line = widget.readingLine;
    if (line != null && line != old.readingLine) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _keys[line]?.currentContext;
        if (ctx != null && ctx.mounted) {
          Scrollable.ensureVisible(
            ctx,
            alignment: 0.3,
            duration: const Duration(milliseconds: 250),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.headlineSmall!
        .copyWith(fontWeight: FontWeight.w500, height: 1.35);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.lines.length; i++)
          _line(i, widget.lines[i], base),
      ],
    );
  }

  Widget _line(int index, String text, TextStyle base) {
    final active = index == widget.readingLine;
    final start = widget.wordStart;
    final end = widget.wordEnd;
    final hasWord =
        active &&
        start != null &&
        end != null &&
        start >= 0 &&
        end <= text.length &&
        start < end;
    final span = hasWord
        ? TextSpan(
            children: [
              TextSpan(text: text.substring(0, start)),
              TextSpan(
                text: text.substring(start, end),
                style: const TextStyle(
                  backgroundColor: AlalayTheme.highlight,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                  decorationThickness: 3,
                ),
              ),
              TextSpan(text: text.substring(end)),
            ],
          )
        : TextSpan(text: text);
    return Container(
      key: _keys.putIfAbsent(index, GlobalKey.new),
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: active ? AlalayTheme.highlightPale : null,
        border: Border(
          left: BorderSide(
            color: active ? AlalayTheme.primary : Colors.transparent,
            width: 6,
          ),
        ),
      ),
      child: Text.rich(span, style: base),
    );
  }
}
