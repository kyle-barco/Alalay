import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/sanayin_controller.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/big_action_button.dart';
import '../../widgets/caption_view.dart';

/// Sanayin (SA-01 to SA-08): the invitation, then up to three recall
/// questions with a spoken and captioned copy. Shows no score.
class SanayinScreen extends StatefulWidget {
  const SanayinScreen({super.key});

  @override
  State<SanayinScreen> createState() => _SanayinScreenState();
}

class _SanayinScreenState extends State<SanayinScreen> {
  final TextEditingController _typed = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SanayinController>().start();
    });
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _send(SanayinController c) {
    final text = _typed.text;
    _typed.clear();
    c.answer(text);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SanayinController>();
    final asking =
        c.phase == SanayinPhase.asking || c.phase == SanayinPhase.listening;
    return Scaffold(
      appBar: AppBar(title: const Text(StringsFil.sanayinTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AlalayTheme.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CaptionView(
                text: c.caption,
                speaking: c.isSpeaking,
                onRepeat: c.repeatCaption,
                onSlower: c.repeatSlower,
              ),
              const SizedBox(height: 16),
              if (c.phase == SanayinPhase.invited) ...[
                BigActionButton(
                  label: StringsFil.oo,
                  icon: Icons.check,
                  height: AlalayTheme.minButtonHeight,
                  color: AlalayTheme.confirm,
                  onPressed: c.accept,
                ),
                const SizedBox(height: 12),
                BigActionButton(
                  label: StringsFil.mamayaNaLang,
                  icon: Icons.schedule,
                  height: AlalayTheme.minButtonHeight,
                  onPressed: c.later,
                ),
              ] else if (asking) ...[
                BigActionButton(
                  label: c.phase == SanayinPhase.listening
                      ? StringsFil.nakikinig
                      : StringsFil.speakQuestion,
                  icon: Icons.mic,
                  height: AlalayTheme.minButtonHeight,
                  onPressed: c.phase == SanayinPhase.listening
                      ? null
                      : c.listen,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _typed,
                  decoration: const InputDecoration(
                    labelText: StringsFil.typeAnswer,
                  ),
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(c),
                ),
                const SizedBox(height: 12),
                BigActionButton(
                  label: StringsFil.sendAnswer,
                  icon: Icons.send,
                  height: AlalayTheme.minButtonHeight,
                  color: AlalayTheme.confirm,
                  onPressed: () => _send(c),
                ),
                const SizedBox(height: 12),
                BigActionButton(
                  label: StringsFil.hindiKoMaalala,
                  icon: Icons.help_outline,
                  height: AlalayTheme.minButtonHeight,
                  color: AlalayTheme.danger,
                  onPressed: c.dontRemember,
                ),
              ] else if (c.phase == SanayinPhase.done)
                BigActionButton(
                  label: StringsFil.isara,
                  icon: Icons.close,
                  height: AlalayTheme.minButtonHeight,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
