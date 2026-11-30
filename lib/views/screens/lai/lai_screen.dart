import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/lai_controller.dart';
import '../../../controllers/shell_controller.dart';
import '../../../models/memory.dart';
import '../../../models/parsed_intent.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/chat_bubbles.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/lai_icon.dart';
import '../../widgets/page_header.dart';
import '../../widgets/urgent_alert_sheet.dart';
import '../../widgets/motion/listening_pulse.dart';
import '../../widgets/motion/phase_switcher.dart';

/// The Lai tab (Lai, LaiAsk, LaiGuard, LaiSaved, LaiListen in the design
/// refs): the chat so far, an Oo/Hindi question before anything is saved,
/// and a pinned "Pindutin para magsalita" button.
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
    return PhaseSwitcher(
      child: c.listening
          ? _Listening(key: const ValueKey('listening'), c: c)
          : _chat(context, c),
    );
  }

  Widget _chat(BuildContext context, LaiController c) {
    return Scaffold(
      key: const ValueKey('chat'),
      body: Column(
        children: [
          const PageHeader(
            title: StringsFil.laiTitle,
            caption: StringsFil.laiStatus,
            captionDot: true,
            centerTitle: false,
            leading: HeaderDisc(
              filled: true,
              child: LaiIcon(size: 22, color: AlalayTheme.ink),
            ),
            trailing: HeaderDisc(icon: Icons.volume_up_outlined),
          ),
          Expanded(
            // Reversed like a chat: anchored at the bottom so the newest
            // entry stays in view; children are listed newest first.
            child: ListView(
              reverse: true,
              padding: const EdgeInsets.all(AlalayTheme.gutter),
              children: _entries(c).reversed.toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AlalayTheme.gutter,
              AlalayTheme.space8,
              AlalayTheme.gutter,
              // Clears the raised Lai button of the tab bar below.
              AlalayTheme.space16 + AlalayTheme.laiRaise,
            ),
            child: ElevatedButton.icon(
              onPressed: c.listen,
              icon: const Icon(Icons.mic_none),
              label: const Text(StringsFil.pressToSpeak),
            ),
          ),
        ],
      ),
    );
  }

  /// The chat, oldest first: date pill, bubbles and what hangs under the
  /// newest Lai reply.
  List<Widget> _entries(LaiController c) {
    final messages = c.messages;
    const gap = SizedBox(height: AlalayTheme.space16);
    final out = <Widget>[];
    if (messages.isNotEmpty) {
      out.add(DatePill(label: StringsFil.todayAt(messages.first.at)));
    }
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      final latest = i == messages.length - 1;
      out.add(gap);
      if (m.isUser) {
        out.add(UserBubble(text: m.text, time: StringsFil.clockLabel(m.at)));
      } else {
        out.add(
          LaiBubble(text: m.text, below: latest ? _below(c, m) : const []),
        );
      }
    }
    if (c.pendingQuestion != null) {
      out
        ..add(gap)
        ..add(StackedAnswers(onYes: c.confirm, onNo: c.cancel));
    }
    return out;
  }

  /// Extras under the newest Lai reply: Ulitin and Mas mabagal, plus the
  /// guard note or the saved card.
  List<Widget> _below(LaiController c, LaiMessage m) {
    if (m.kind == LaiMessageKind.ask) return const [];
    final saved = m.saved;
    return [
      if (m.kind == LaiMessageKind.saved && saved != null)
        SavedCard(
          icon: _iconFor(saved.category),
          title: StringsFil.savedCardTitle(saved.category),
          subtitle: StringsFil.savedAt(m.at),
        ),
      Wrap(
        spacing: AlalayTheme.space8,
        runSpacing: AlalayTheme.space8,
        children: [
          PillButton(
            icon: Icons.sync,
            label: StringsFil.ulitin,
            onPressed: c.repeatCaption,
          ),
          PillButton(
            icon: Icons.speed,
            label: StringsFil.masMabagal,
            onPressed: c.repeatSlower,
          ),
          if (m.kind == LaiMessageKind.saved)
            PillButton(
              icon: Icons.undo,
              label: StringsFil.mali,
              onPressed: c.undoLastSave,
            ),
        ],
      ),
      if (m.kind == LaiMessageKind.guard)
        const NoteBox(
          icon: Icons.verified_user_outlined,
          text: StringsFil.laiGuardNote,
        ),
    ];
  }

  IconData _iconFor(MemoryCategory c) => switch (c) {
    MemoryCategory.itemLocation => Icons.visibility_outlined,
    MemoryCategory.homeCheck => Icons.door_front_door_outlined,
    MemoryCategory.medicineLog => Icons.medication_outlined,
    MemoryCategory.conversationNote => Icons.chat_bubble_outline,
    MemoryCategory.personalInfo => Icons.person_outline,
    MemoryCategory.document => Icons.description_outlined,
  };
}

/// Full dark screen while the microphone is open (LaiListen in the refs):
/// a yellow mic in rings, "Nakikinig po...", the words so far, "Tapos na"
/// and "Kanselahin".
class _Listening extends StatelessWidget {
  const _Listening({super.key, required this.c});

  final LaiController c;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final heard = c.heard;
    const mic = AlalayTheme.listenMic;
    return Scaffold(
      backgroundColor: AlalayTheme.inkDark,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AlalayTheme.space8,
                vertical: AlalayTheme.space4,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: AlalayTheme.minButtonHeight,
                    height: AlalayTheme.minButtonHeight,
                    child: HeaderDisc(
                      icon: Icons.close,
                      light: true,
                      label: StringsFil.kanselahin,
                      onTap: c.cancelListening,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      StringsFil.laiTitle,
                      textAlign: TextAlign.center,
                      style: text.titleSmall?.copyWith(
                        color: AlalayTheme.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AlalayTheme.minButtonHeight),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AlalayTheme.gutterWide),
                  child: Column(
                    children: [
                      ExcludeSemantics(
                        child: ListeningPulse(
                          child: SizedBox(
                            width: mic * 2.4,
                            height: mic * 2.4,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                for (final (scale, alpha) in const [
                                  (2.4, 0.12),
                                  (1.9, 0.22),
                                  (1.45, 0.38),
                                ])
                                  Container(
                                    width: mic * scale,
                                    height: mic * scale,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AlalayTheme.accent.withValues(
                                          alpha: alpha,
                                        ),
                                      ),
                                    ),
                                  ),
                                Container(
                                  width: mic,
                                  height: mic,
                                  decoration: const BoxDecoration(
                                    color: AlalayTheme.accent,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.mic_none,
                                    size: 36,
                                    color: AlalayTheme.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AlalayTheme.space24),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          StringsFil.nakikinig,
                          textAlign: TextAlign.center,
                          style: text.headlineSmall?.copyWith(
                            color: AlalayTheme.onPrimary,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      if (heard.isNotEmpty) ...[
                        const SizedBox(height: AlalayTheme.space16),
                        Text(
                          StringsFil.narinigKoPo,
                          style: text.labelSmall?.copyWith(
                            color: AlalayTheme.onDarkSoft,
                          ),
                        ),
                        const SizedBox(height: AlalayTheme.space4),
                        Text(
                          '“$heard”',
                          textAlign: TextAlign.center,
                          style: text.titleLarge?.copyWith(
                            color: AlalayTheme.accent,
                          ),
                        ),
                      ],
                      const SizedBox(height: AlalayTheme.space16),
                      Text(
                        StringsFil.stopsWhenQuiet,
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(
                          color: AlalayTheme.onDarkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AlalayTheme.gutter,
                0,
                AlalayTheme.gutter,
                AlalayTheme.space8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ElevatedButton(
                    onPressed: c.stopListening,
                    child: const Text(StringsFil.taposNa),
                  ),
                  TextButton(
                    onPressed: c.cancelListening,
                    style: TextButton.styleFrom(
                      foregroundColor: AlalayTheme.onPrimary,
                    ),
                    child: const Text(
                      StringsFil.kanselahin,
                      style: TextStyle(decoration: TextDecoration.underline),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
