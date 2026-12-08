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
import '../../widgets/list_row.dart';
import '../../widgets/page_header.dart';
import '../../widgets/urgent_alert_sheet.dart';
import '../../widgets/alalay_icons.dart';
import '../../widgets/mic_bar.dart';

/// The Lai tab (Lai, LaiAsk, LaiGuard, LaiSaved, LaiListen in the design
/// refs): the chat so far, an Oo/Hindi question before anything is saved,
/// and a pinned "Pindutin para magsalita" button.
class LaiScreen extends StatefulWidget {
  const LaiScreen({super.key});

  @override
  State<LaiScreen> createState() => _LaiScreenState();
}

class _LaiScreenState extends State<LaiScreen> with WidgetsBindingObserver {
  late final LaiController _c = context.read<LaiController>();
  final TextEditingController _input = TextEditingController();
  bool _sheetOpen = false;

  /// The bottom row shows the text box instead of the mic bar.
  bool _typing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c.addListener(_onChange);
    _c.refreshStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _c.refreshStatus();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c.removeListener(_onChange);
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    _c.send(text);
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
    if (c.listening) return _Listening(c: c);
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: StringsFil.laiTitle,
            caption: c.online
                ? StringsFil.laiStatusOnline
                : c.aiMissing
                ? StringsFil.laiStatusNoAi
                : StringsFil.laiStatusOffline,
            captionDot: c.online,
            centerTitle: false,
            leading: const HeaderDisc(
              filled: true,
              child: LaiIcon(
                size: AlalayTheme.laiAvatarGlyph,
                color: AlalayTheme.onAccent,
              ),
            ),
            trailing: HeaderDisc(
              icon: AlalayGlyph.refresh,
              label: StringsFil.bagongUsapan,
              onTap: c.busy ? null : c.askClearChat,
            ),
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
              // The tab bar's raised Lai button already has its own room.
              AlalayTheme.space8,
            ),
            // One row either way, so large text still leaves room for the chat.
            child: _typing
                ? _TypeBox(
                    controller: _input,
                    enabled: !c.busy,
                    onSend: _send,
                    onClose: () => setState(() => _typing = false),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: MicBar(onPressed: c.busy ? null : c.listen),
                      ),
                      const SizedBox(width: AlalayTheme.space8),
                      _RoundButton(
                        glyph: AlalayGlyph.chat,
                        tooltip: StringsFil.magType,
                        onPressed: () => setState(() => _typing = true),
                      ),
                    ],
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
          LaiBubble(
            text: m.text,
            below: [
              if (m.fallback && m.kind != LaiMessageKind.ask)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: TagPill(label: StringsFil.offlineAnswerTag),
                ),
              if (m.failed)
                Align(
                  alignment: Alignment.centerLeft,
                  child: PillButton(
                    icon: AlalayGlyph.refresh,
                    label: StringsFil.subukanUlit,
                    onPressed: c.busy ? null : () => c.retry(m),
                  ),
                ),
              if (latest) ..._below(c, m),
            ],
          ),
        );
      }
    }
    if (c.thinking) {
      out
        ..add(gap)
        ..add(const LaiBubble(text: '${StringsFil.laiThinking}…'));
    }
    if (c.pendingQuestion != null) {
      out
        ..add(gap)
        ..add(
          StackedAnswers(
            onYes: c.confirm,
            onNo: c.cancel,
            indent: AlalayTheme.answerIndent,
          ),
        );
    }
    return out;
  }

  /// Extras under the newest Lai reply: Ulitin and Mas mabagal, plus the
  /// guard note or the saved card.
  List<Widget> _below(LaiController c, LaiMessage m) {
    if (m.kind == LaiMessageKind.ask) return const [];
    final saved = m.savedCategory;
    return [
      if (m.kind == LaiMessageKind.saved && saved != null)
        SavedCard(
          icon: _iconFor(saved),
          title: StringsFil.savedCardTitle(saved),
          subtitle: StringsFil.savedAt(m.at),
        ),
      Wrap(
        spacing: AlalayTheme.space8,
        runSpacing: AlalayTheme.space8,
        children: [
          PillButton(
            icon: AlalayGlyph.refresh,
            label: StringsFil.ulitin,
            onPressed: c.repeatCaption,
          ),
          PillButton(
            icon: AlalayGlyph.gauge,
            label: StringsFil.masMabagal,
            onPressed: c.repeatSlower,
          ),
          if (m.kind == LaiMessageKind.saved)
            PillButton(
              icon: AlalayGlyph.undo,
              label: StringsFil.mali,
              onPressed: c.undoLastSave,
            ),
        ],
      ),
      if (m.kind == LaiMessageKind.guard)
        const NoteBox(
          icon: AlalayGlyph.shieldCheck,
          text: StringsFil.laiGuardNote,
        ),
    ];
  }

  AlalayGlyph _iconFor(MemoryCategory c) => switch (c) {
    MemoryCategory.itemLocation => AlalayGlyph.glasses,
    MemoryCategory.homeCheck => AlalayGlyph.door,
    MemoryCategory.medicineLog => AlalayGlyph.medicine,
    MemoryCategory.conversationNote => AlalayGlyph.chat,
    MemoryCategory.personalInfo => AlalayGlyph.user,
    MemoryCategory.document => AlalayGlyph.document,
  };
}

/// Full dark screen while the microphone is open (LaiListen in the refs):
/// a yellow mic in rings, "Nakikinig po...", the words so far, "Tapos na"
/// and "Kanselahin".
class _Listening extends StatelessWidget {
  const _Listening({required this.c});

  final LaiController c;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final heard = c.heard;
    const mic = AlalayTheme.listenMic;
    return Scaffold(
      backgroundColor: context.colors.inkDark,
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
                      icon: AlalayGlyph.close,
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
                                child: AlalayIcon(
                                  AlalayGlyph.mic,
                                  size: 36,
                                  color: context.colors.ink,
                                ),
                              ),
                            ],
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
                            color: context.colors.onDarkSoft,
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
                          color: context.colors.onDarkSoft,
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

/// "Mag-type dito", a send button, and a mic button to go back to speaking.
class _TypeBox extends StatelessWidget {
  const _TypeBox({
    required this.controller,
    required this.enabled,
    required this.onSend,
    required this.onClose,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            enabled: enabled,
            autofocus: true,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.send,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (_) => onSend(),
            decoration: const InputDecoration(
              hintText: StringsFil.typeMessageHint,
            ),
          ),
        ),
        const SizedBox(width: AlalayTheme.space8),
        _RoundButton(
          glyph: AlalayGlyph.send,
          tooltip: StringsFil.sendAnswer,
          onPressed: enabled ? onSend : null,
        ),
        const SizedBox(width: AlalayTheme.space8),
        _RoundButton(
          glyph: AlalayGlyph.mic,
          tooltip: StringsFil.pressToSpeak,
          onPressed: onClose,
          filled: false,
        ),
      ],
    );
  }
}

/// A 64 dp round icon button with a spoken label (the tooltip).
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.glyph,
    required this.tooltip,
    required this.onPressed,
    this.filled = true,
  });

  final AlalayGlyph glyph;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: filled ? AlalayTheme.accent : context.colors.card,
        minimumSize: const Size.square(AlalayTheme.minButtonHeight),
      ),
      icon: AlalayIcon(
        glyph,
        size: AlalayTheme.micGlyph,
        color: filled ? AlalayTheme.onAccent : context.colors.ink,
      ),
    );
  }
}
