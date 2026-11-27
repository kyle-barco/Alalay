import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/lai_controller.dart';
import '../../../controllers/shell_controller.dart';
import '../../../models/parsed_intent.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/chat_bubbles.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/page_header.dart';
import '../../widgets/urgent_alert_sheet.dart';

/// The Lai tab (Lai, LaiAsk, LaiListen in the design refs): what the senior
/// said as a yellow bubble, Lai's reply as a beige one with Ulitin and Mas
/// mabagal, an Oo/Hindi question before anything is saved, and a pinned
/// "Pindutin para magsalita" button.
class LaiScreen extends StatefulWidget {
  const LaiScreen({super.key});

  @override
  State<LaiScreen> createState() => _LaiScreenState();
}

class _LaiScreenState extends State<LaiScreen> {
  late final LaiController _c = context.read<LaiController>();
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onChange);
  }

  @override
  void dispose() {
    _c.removeListener(_onChange);
    super.dispose();
  }

  /// "Buksan ang Paalala": switches tab or pushes the screen, once.
  void _openRequested() {
    final screen = _c.screenRequest;
    if (screen == null) return;
    _c.clearScreenRequest();
    final tab = ShellController.tabFor(screen);
    if (tab != null) {
      context.read<ShellController>().select(tab);
      return;
    }
    final route = switch (screen) {
      AppScreen.basahin => AppRoutes.basahin,
      AppScreen.paalala => AppRoutes.paalala,
      AppScreen.sanayin => AppRoutes.sanayin,
      _ => AppRoutes.pamilya,
    };
    Navigator.of(context).pushNamed(route);
  }

  /// Shows the call buttons as soon as urgent words are detected (CH-11).
  void _onChange() {
    if (mounted) _openRequested();
    if (_c.urgent && !_sheetOpen && mounted) {
      _sheetOpen = true;
      UrgentAlertSheet.show(
        context,
        hasFamilyPhone: _c.hasFamilyPhone,
        onCallFamily: _c.callFamily,
        onCall911: _c.call911,
      ).whenComplete(() {
        _sheetOpen = false;
        _c.dismissUrgent();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<LaiController>();
    final question = c.pendingQuestion;
    if (c.listening) return _Listening(heard: c.heard);
    // The Oo/Hindi question and the mic button are pinned at the bottom, so
    // neither scrolls out of view at large text sizes.
    return Scaffold(
      body: Column(
        children: [
          const PageHeader(
            title: StringsFil.laiTitle,
            caption: StringsFil.laiStatus,
            centerTitle: false,
            leading: HeaderDisc(icon: Icons.graphic_eq, filled: true),
          ),
          Expanded(
            // Reversed like a chat: anchored at the bottom so Lai's newest
            // reply stays in view; children are listed newest first.
            child: ListView(
              reverse: true,
              padding: const EdgeInsets.all(AlalayTheme.gutter),
              children: [
                if (c.caption.isNotEmpty)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LaiAvatar(),
                      const SizedBox(width: AlalayTheme.space8),
                      Expanded(
                        child: CaptionView(
                          text: c.caption,
                          speaking: c.isSpeaking,
                          onRepeat: c.repeatCaption,
                          onSlower: c.repeatSlower,
                        ),
                      ),
                    ],
                  ),
                if (c.heard.isNotEmpty) ...[
                  const SizedBox(height: AlalayTheme.space16),
                  UserBubble(text: c.heard),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AlalayTheme.gutter,
              0,
              AlalayTheme.gutter,
              // Clears the raised Lai button of the tab bar below.
              AlalayTheme.space16 + AlalayTheme.laiRaise,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (question != null) ...[
                  ConfirmCard(
                    question: question,
                    onYes: c.confirm,
                    onNo: c.cancel,
                  ),
                  const SizedBox(height: AlalayTheme.space12),
                ],
                ElevatedButton.icon(
                  onPressed: c.listen,
                  icon: const Icon(Icons.mic_none),
                  label: const Text(StringsFil.pressToSpeak),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Full dark screen while the microphone is open (LaiListen in the refs):
/// a big yellow mic in a ring, "Nakikinig po..." and the words so far.
class _Listening extends StatelessWidget {
  const _Listening({required this.heard});

  final String heard;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const mic = AlalayTheme.iconDisc * 1.75;
    return Scaffold(
      backgroundColor: AlalayTheme.inkDark,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AlalayTheme.gutterWide),
            child: Column(
              children: [
                ExcludeSemantics(
                  child: Container(
                    padding: const EdgeInsets.all(AlalayTheme.space24),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AlalayTheme.accent.withValues(alpha: 0.35),
                        width: AlalayTheme.borderThin,
                      ),
                    ),
                    child: Container(
                      width: mic,
                      height: mic,
                      decoration: const BoxDecoration(
                        color: AlalayTheme.accent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.mic_none,
                        size: 48,
                        color: AlalayTheme.ink,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AlalayTheme.space24 * 2),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    StringsFil.nakikinig,
                    textAlign: TextAlign.center,
                    style: text.headlineSmall?.copyWith(
                      color: AlalayTheme.onPrimary,
                    ),
                  ),
                ),
                if (heard.isNotEmpty) ...[
                  const SizedBox(height: AlalayTheme.space16),
                  Text(
                    StringsFil.narinigKoPo,
                    style: text.labelSmall?.copyWith(
                      color: AlalayTheme.onDarkMuted,
                    ),
                  ),
                  Text(
                    '“$heard”',
                    textAlign: TextAlign.center,
                    style: text.titleLarge?.copyWith(color: AlalayTheme.accent),
                  ),
                ],
                const SizedBox(height: AlalayTheme.space16),
                Text(
                  StringsFil.stopsWhenQuiet,
                  textAlign: TextAlign.center,
                  style: text.bodySmall?.copyWith(
                    color: AlalayTheme.onDarkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
