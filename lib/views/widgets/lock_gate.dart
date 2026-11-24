import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';

/// Shown instead of the Library or Pamilya on a shared phone until the
/// fingerprint or the PIN is given.
class LockGate extends StatefulWidget {
  const LockGate({
    super.key,
    required this.showFingerprint,
    required this.onFingerprint,
    required this.onPin,
  });

  final bool showFingerprint;
  final Future<bool> Function() onFingerprint;
  final Future<bool> Function(String pin) onPin;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> {
  final TextEditingController _pin = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await widget.onPin(_pin.text);
    if (!ok && mounted) _pin.clear();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(AlalayTheme.gutter),
      children: [
        const Icon(Icons.lock, size: 72, color: AlalayTheme.primary),
        const SizedBox(height: 12),
        Text(
          StringsFil.lockedTitle,
          textAlign: TextAlign.center,
          style: text.headlineSmall,
        ),
        const SizedBox(height: 24),
        if (widget.showFingerprint) ...[
          ElevatedButton.icon(
            icon: const Icon(Icons.fingerprint, color: AlalayTheme.onPrimary),
            label: const Text(StringsFil.unlockFingerprint),
            onPressed: widget.onFingerprint,
          ),
          const SizedBox(height: 24),
        ],
        Text(StringsFil.unlockPin, style: text.titleMedium),
        const SizedBox(height: 8),
        TextField(
          controller: _pin,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 4,
          style: text.headlineSmall,
          decoration: const InputDecoration(labelText: StringsFil.pinLabel),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _submit,
          child: const Text(StringsFil.buksan),
        ),
      ],
    );
  }
}
