import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';
import 'alalay_icons.dart';

/// Shown instead of the Library or Pamilya on a shared phone until the
/// fingerprint or the PIN is given (Lock in the design refs): four dots and
/// a large keypad; the fingerprint is the bottom-right key. The PIN is
/// checked as soon as the fourth digit is pressed.
///
/// The host screen shows the "Naka-lock" heading above this.
class LockGate extends StatefulWidget {
  const LockGate({
    super.key,
    required this.showFingerprint,
    required this.onFingerprint,
    required this.onPin,
    this.shrinkWrap = false,
  });

  static const int pinLength = 4;

  final bool showFingerprint;
  final Future<bool> Function() onFingerprint;
  final Future<bool> Function(String pin) onPin;
  final bool shrinkWrap;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> {
  String _pin = '';
  bool _checking = false;

  Future<void> _press(String digit) async {
    if (_checking || _pin.length >= LockGate.pinLength) return;
    setState(() => _pin += digit);
    if (_pin.length < LockGate.pinLength) return;
    _checking = true;
    final ok = await widget.onPin(_pin);
    _checking = false;
    if (!ok && mounted) setState(() => _pin = '');
  }

  void _erase() {
    if (_pin.isEmpty || _checking) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget key(String d) => _Key(
      key: ValueKey('pin-$d'),
      label: d,
      onTap: () => _press(d),
      child: Text(d, style: text.headlineSmall),
    );
    return ListView(
      shrinkWrap: widget.shrinkWrap,
      physics: widget.shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.all(AlalayTheme.gutterWide),
      children: [
        Text(
          StringsFil.unlockPin,
          textAlign: TextAlign.center,
          style: text.titleMedium,
        ),
        const SizedBox(height: AlalayTheme.space16),
        Semantics(
          label: '${_pin.length} ng ${LockGate.pinLength}',
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < LockGate.pinLength; i++)
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: AlalayTheme.space8,
                  ),
                  width: AlalayTheme.space16,
                  height: AlalayTheme.space16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length ? context.colors.inkDark : null,
                    border: Border.all(
                      color: context.colors.inkDark,
                      width: AlalayTheme.borderThin,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AlalayTheme.space24),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          _KeyRow(children: [for (final d in row) key(d)]),
        _KeyRow(
          children: [
            _Key(
              label: MaterialLocalizations.of(context).deleteButtonTooltip,
              flat: true,
              onTap: _erase,
              child: const Icon(Icons.backspace_outlined),
            ),
            key('0'),
            if (widget.showFingerprint)
              _Key(
                label: StringsFil.unlockFingerprint,
                flat: true,
                onTap: widget.onFingerprint,
                child: const AlalayIcon(AlalayGlyph.fingerprint, size: 36),
              )
            else
              const SizedBox.shrink(),
          ],
        ),
        const SizedBox(height: AlalayTheme.space16),
        Text(
          StringsFil.lockNote,
          textAlign: TextAlign.center,
          style: text.bodySmall,
        ),
      ],
    );
  }
}

class _KeyRow extends StatelessWidget {
  const _KeyRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AlalayTheme.space12),
    child: Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: AlalayTheme.space12),
          Expanded(child: children[i]),
        ],
      ],
    ),
  );
}

/// One keypad key: a beige pill, or no fill when [flat].
class _Key extends StatelessWidget {
  const _Key({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
    this.flat = false,
  });

  final String label;
  final VoidCallback onTap;
  final Widget child;
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AlalayTheme.radiusCard);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: flat ? Colors.transparent : context.colors.card,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: SizedBox(
            height: AlalayTheme.minButtonHeight,
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: child),
            ),
          ),
        ),
      ),
    );
  }
}
