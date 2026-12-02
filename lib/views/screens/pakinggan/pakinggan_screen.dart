import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/pakinggan_controller.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/alalay_icons.dart';
import '../../widgets/big_action_button.dart';
import '../../widgets/page_header.dart';

/// Pakinggan (CH-13): continuous speech-to-text captioning for conversations,
/// displaying recognized speech in large text and allowing one-tap saving as
/// a conversation note.
class PakingganScreen extends StatefulWidget {
  const PakingganScreen({super.key});

  @override
  State<PakingganScreen> createState() => _PakingganScreenState();
}

class _PakingganScreenState extends State<PakingganScreen> {
  late final PakingganController _controller;

  @override
  void initState() {
    super.initState();
    _controller = context.read<PakingganController>();
  }

  @override
  void dispose() {
    _controller.pauseListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<PakingganController>();
    final colors = context.colors;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: StringsFil.pakingganTitle,
            subtitle: StringsFil.pakingganSubtitle,
            caption: c.listening ? StringsFil.nakikinig : null,
            captionDot: c.listening,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AlalayTheme.gutterWide),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (c.error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(AlalayTheme.space16),
                      decoration: BoxDecoration(
                        color: colors.dangerSoft,
                        borderRadius: BorderRadius.circular(
                          AlalayTheme.radiusCard,
                        ),
                      ),
                      child: Text(
                        c.error!,
                        style: text.bodyLarge?.copyWith(color: colors.danger),
                      ),
                    ),
                    const SizedBox(height: AlalayTheme.space16),
                  ],
                  Container(
                    constraints: const BoxConstraints(minHeight: 220),
                    padding: const EdgeInsets.all(AlalayTheme.space20),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(
                        AlalayTheme.radiusCard,
                      ),
                      border: Border.all(
                        color: c.listening
                            ? AlalayTheme.accent
                            : colors.outlineSoft,
                        width: c.listening ? 2 : 1,
                      ),
                    ),
                    child: Text(
                      c.hasTranscript ? c.transcript : StringsFil.pakingganHint,
                      style: text.headlineSmall?.copyWith(
                        color: c.hasTranscript ? colors.ink : colors.inkMuted,
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: AlalayTheme.space20),
                  BigActionButton(
                    label: c.listening
                        ? StringsFil.pakingganPause
                        : (c.hasTranscript
                              ? StringsFil.pakingganResume
                              : StringsFil.simulan),
                    icon: c.listening ? AlalayGlyph.close : AlalayGlyph.mic,
                    color: c.listening ? colors.card : AlalayTheme.accent,
                    onPressed: c.listening
                        ? c.pauseListening
                        : c.startListening,
                  ),
                  const SizedBox(height: AlalayTheme.space12),
                  if (c.hasTranscript) ...[
                    BigActionButton(
                      label: StringsFil.iSaveIto,
                      icon: AlalayGlyph.check,
                      color: colors.confirm,
                      onPressed: c.saveNote,
                    ),
                    const SizedBox(height: AlalayTheme.space12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, AlalayTheme.minButtonHeight),
                      ),
                      onPressed: c.clear,
                      icon: const AlalayIcon(AlalayGlyph.close, size: 20),
                      label: const Text(StringsFil.pakingganClear),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
