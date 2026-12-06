import 'package:flutter/material.dart';

import '../../config/theme.dart';

/// A text field with its label written above it, not floating inside.
///
/// A floating label is cut to "Mobile number ng kapa…" as soon as it is
/// longer than the field, and worse at a large text size. Here the label
/// wraps like any other line, and the typed text uses the body size
/// (`bodyLarge`), so every form reads at the same scale as the rest of the
/// app and grows with the senior's text-size setting.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    this.controller,
    this.hintText,
    this.helperText,
    this.errorText,
    this.suffixText,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.obscureText = false,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController? controller;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final String? suffixText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final bool obscureText;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // TalkBack reads the label with the field below, not twice.
        ExcludeSemantics(child: Text(label, style: text.titleSmall)),
        const SizedBox(height: AlalayTheme.fieldLabelGap),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            textCapitalization: textCapitalization,
            obscureText: obscureText,
            maxLength: maxLength,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            textInputAction: textInputAction,
            autofocus: autofocus,
            style: text.bodyLarge,
            decoration: InputDecoration(
              hintText: hintText,
              helperText: helperText,
              errorText: errorText,
              suffixText: suffixText,
            ),
          ),
        ),
      ],
    );
  }
}
