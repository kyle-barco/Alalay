import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/lai_controller.dart';
import '../../../models/memory.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/chat_bubbles.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/lai_icon.dart';
import '../../widgets/list_row.dart';
import '../../widgets/page_header.dart';
import '../../widgets/alalay_icons.dart';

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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    _c.send(text);
  }

  @override
  Widget build(BuildContext context) {
    // Listening, the urgent sheet and "buksan ang ..." are handled by the
    // app-wide overlay (LaiBubbleOverlay), the same on every tab.
    final c = context.watch<LaiController>();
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
            // Typing only: the navbar's centre button is the mic here.
            child: _TypeBox(
              controller: _input,
              enabled: !c.busy,
              onSend: _send,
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

/// "Mag-type dito" and a send button; the navbar's centre button is the mic.
class _TypeBox extends StatelessWidget {
  const _TypeBox({
    required this.controller,
    required this.enabled,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            enabled: enabled,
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
  });

  final AlalayGlyph glyph;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: AlalayTheme.accent,
        minimumSize: const Size.square(AlalayTheme.minButtonHeight),
      ),
      icon: AlalayIcon(
        glyph,
        size: AlalayTheme.micGlyph,
        color: AlalayTheme.onAccent,
      ),
    );
  }
}
