import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/lai_controller.dart';
import '../../../models/basahin_start.dart';
import '../../../models/memory.dart';
import '../../../models/scanned_document.dart';
import '../../../routes/app_routes.dart';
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
  final FocusNode _inputFocus = FocusNode();

  /// The header's height, measured after layout, so the chat can scroll
  /// under its wave and show through the cut-out.
  final GlobalKey _header = GlobalKey();
  double _headerHeight = 0;

  void _measureHeader() {
    final box = _header.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final h = box.size.height;
    if ((h - _headerHeight).abs() > 0.5 && mounted) {
      setState(() => _headerHeight = h);
    }
  }

  /// Opens the history panel, its circle wave starting at the ☰.
  void _openHistory(BuildContext discContext) {
    final box = discContext.findRenderObject() as RenderBox?;
    final origin = box == null
        ? Offset.zero
        : box.localToGlobal(box.size.center(Offset.zero));
    Navigator.of(context).pushNamed(AppRoutes.laiHistory, arguments: origin);
  }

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
    _inputFocus.dispose();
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureHeader());
    final header = PageHeader(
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
      // ☰: the history panel, with "Bagong usapan" (lai-sessions).
      trailing: Builder(
        builder: (discContext) => HeaderDisc(
          icon: AlalayGlyph.menu,
          label: StringsFil.laiHistory,
          onTap: () => _openHistory(discContext),
        ),
      ),
    );
    // The wave cut-out is see-through: the chat scrolls under it.
    final listTop = math.max(
      0.0,
      _headerHeight - AlalayTheme.headerCurve - AlalayTheme.underWave,
    );
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  // An empty chat shows a greeting and things to try (as
                  // chat apps do); otherwise the chat, reversed like a chat:
                  // anchored at the bottom so the newest entry stays in
                  // view; children are newest first.
                  child:
                      c.messages.isEmpty &&
                          !c.thinking &&
                          c.pendingQuestion == null
                      ? _EmptyChat(
                          top: listTop,
                          greeting: c.greeting,
                          enabled: !c.busy,
                          onAsk: _c.send,
                          onRemember: _startRemember,
                          onRead: _attach,
                        )
                      : ListView(
                          reverse: true,
                          padding: EdgeInsets.fromLTRB(
                            AlalayTheme.gutter,
                            listTop + AlalayTheme.gutter,
                            AlalayTheme.gutter,
                            AlalayTheme.gutter,
                          ),
                          children: _entries(c).reversed.toList(),
                        ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: KeyedSubtree(key: _header, child: header),
                ),
              ],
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
            child: _InputRow(
              controller: _input,
              focusNode: _inputFocus,
              enabled: !c.busy,
              onSend: _send,
              onAttach: c.busy ? null : _attach,
            ),
          ),
        ],
      ),
    );
  }

  /// "Ipatanda ang isang bagay": starts the sentence in the box for the
  /// senior to finish ("Tandaan mo, ...").
  void _startRemember() {
    _input.text = StringsFil.rememberStart;
    _input.selection = TextSelection.collapsed(offset: _input.text.length);
    _inputFocus.requestFocus();
  }

  /// "+": take or pick a photo; Basahin reads it on the phone and Lai
  /// summarises it in the chat (lai-photo).
  Future<void> _attach() async {
    final lai = context.read<LaiController>();
    final gallery = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AlalayTheme.gutter,
            0,
            AlalayTheme.gutter,
            AlalayTheme.space16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListRow(
                icon: AlalayGlyph.camera,
                title: StringsFil.takePhoto,
                onTap: () => Navigator.of(sheet).pop(false),
              ),
              ListRow(
                icon: AlalayGlyph.image,
                title: StringsFil.pickPhoto,
                divider: false,
                onTap: () => Navigator.of(sheet).pop(true),
              ),
            ],
          ),
        ),
      ),
    );
    if (gallery == null || !mounted) return;
    final doc = await Navigator.of(context).pushNamed<ScannedDocument>(
      AppRoutes.basahin,
      arguments: BasahinStart.forLai(gallery: gallery),
    );
    if (doc != null) await lai.attachDocument(doc);
  }

  /// "Buksan sa Basahin": the photo's full text with Basahin's reading.
  void _openInBasahin(LaiController c) {
    final doc = c.document;
    if (doc == null) return;
    Navigator.of(context)
        .pushNamed(AppRoutes.basahin, arguments: BasahinStart.show(doc));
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
        // Her newest reply works like the floating message: tap for
        // slower, stop, again (CC-02).
        // Only Lai's own newest reply replays her caption; a notice from
        // another screen is not what she last said.
        final live =
            latest && !c.thinking && !m.notice && m.kind != LaiMessageKind.ask;
        out.add(
          LaiBubble(
            text: m.text,
            notice: m.notice,
            action: live ? c.captionAction : null,
            speaking: live && c.isSpeaking,
            onTap: live ? c.tapCaption : null,
            below: [
              if (m.fallback && m.kind != LaiMessageKind.ask)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: TagPill(label: StringsFil.offlineAnswerTag),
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

  /// Extras under the newest Lai reply: the saved card with "Mali", or the
  /// guard note. Replaying is a tap on the bubble itself.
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
      if (m.kind == LaiMessageKind.saved)
        Align(
          alignment: Alignment.centerLeft,
          child: PillButton(
            icon: AlalayGlyph.undo,
            label: StringsFil.mali,
            onPressed: c.undoLastSave,
          ),
        ),
      if (m.kind == LaiMessageKind.guard)
        const NoteBox(
          icon: AlalayGlyph.shieldCheck,
          text: StringsFil.laiGuardNote,
        ),
      if (c.hasDocument && !m.isUser)
        Align(
          alignment: Alignment.centerLeft,
          child: PillButton(
            icon: AlalayGlyph.document,
            label: StringsFil.openInBasahin,
            onPressed: () => _openInBasahin(c),
          ),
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

/// The chat input: "+" for a photo on the left, outside, then a rounded
/// box with the text and a yellow send icon inside. The send icon dims
/// while Lai answers or the box is empty, but never disappears.
class _InputRow extends StatefulWidget {
  const _InputRow({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.onSend,
    required this.onAttach,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final VoidCallback onSend;
  final VoidCallback? onAttach;

  @override
  State<_InputRow> createState() => _InputRowState();
}

class _InputRowState extends State<_InputRow> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final canSend = widget.enabled && widget.controller.text.trim().isNotEmpty;
    // One slim box, like a messaging app: + inside on the left, the text,
    // and the send plane on the right.
    return Container(
      constraints: const BoxConstraints(minHeight: AlalayTheme.inputBoxHeight),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusInput),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _BoxButton(
            glyph: AlalayGlyph.plusCircle,
            label: StringsFil.attachPhoto,
            color: colors.ink,
            onTap: widget.onAttach,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AlalayTheme.space12,
              ),
              child: TextField(
                controller: widget.controller,
                focusNode: widget.focusNode,
                enabled: widget.enabled,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => widget.onSend(),
                // Yellow, so it shows on the dark and the light box.
                cursorColor: AlalayTheme.accent,
                cursorWidth: AlalayTheme.cursorWidth,
                decoration: const InputDecoration(
                  hintText: StringsFil.typeMessageHint,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
          // Always drawn; only its colour says whether it can send.
          _BoxButton(
            glyph: AlalayGlyph.sendPlane,
            label: StringsFil.sendAnswer,
            strokeWidth: AlalayTheme.sendStroke,
            color: canSend
                ? AlalayTheme.accent
                : AlalayTheme.accent.withValues(
                    alpha: AlalayTheme.sendDimAlpha,
                  ),
            onTap: canSend ? widget.onSend : null,
            enabled: canSend,
          ),
        ],
      ),
    );
  }
}

/// An icon button inside the chat box: a square as tall as the box.
class _BoxButton extends StatelessWidget {
  const _BoxButton({
    required this.glyph,
    required this.label,
    required this.color,
    required this.onTap,
    this.strokeWidth = 1.9,
    this.enabled,
  });

  final AlalayGlyph glyph;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final double strokeWidth;

  /// Defaults to whether [onTap] is set.
  final bool? enabled;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: enabled ?? onTap != null,
    label: label,
    excludeSemantics: true,
    child: Tooltip(
      message: label,
      child: InkResponse(
        onTap: onTap,
        radius: AlalayTheme.inputBoxHeight / 2,
        child: SizedBox.square(
          dimension: AlalayTheme.inputBoxHeight,
          child: Center(
            child: AlalayIcon(
              glyph,
              size: AlalayTheme.inputGlyph,
              strokeWidth: strokeWidth,
              color: color,
            ),
          ),
        ),
      ),
    ),
  );
}

/// The empty chat, as chat apps open: a greeting, and a few
/// things to try. A question is asked at once; "Ipatanda" starts the
/// sentence in the box; "Basahin" opens the + photo.
class _EmptyChat extends StatelessWidget {
  const _EmptyChat({
    required this.top,
    required this.greeting,
    required this.enabled,
    required this.onAsk,
    required this.onRemember,
    required this.onRead,
  });

  /// Room left for the header above.
  final double top;
  final String greeting;
  final bool enabled;
  final Future<void> Function(String text) onAsk;
  final VoidCallback onRemember;
  final VoidCallback onRead;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      // Anchored at the bottom like the chat: at large text the things to
      // try sit by the box, and the greeting scrolls up under the header.
      builder: (context, box) => SingleChildScrollView(
        reverse: true,
        padding: EdgeInsets.fromLTRB(
          AlalayTheme.gutter,
          top + AlalayTheme.gutter,
          AlalayTheme.gutter,
          AlalayTheme.gutter,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: math.max(
              0,
              box.maxHeight - top - AlalayTheme.gutter * 2,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(greeting, style: text.headlineSmall),
              ),
              const SizedBox(height: AlalayTheme.space4),
              Text(
                StringsFil.homeHeadline,
                style: text.bodyLarge?.copyWith(color: colors.inkMuted),
              ),
              const SizedBox(height: AlalayTheme.space24),
              Text(
                StringsFil.laiTryLabel,
                style: text.labelMedium?.copyWith(color: colors.inkMuted),
              ),
              const SizedBox(height: AlalayTheme.space8),
              _Suggestion(
                glyph: AlalayGlyph.glasses,
                label: StringsFil.suggestFind,
                onTap: enabled ? () => onAsk(StringsFil.suggestFind) : null,
              ),
              _Suggestion(
                glyph: AlalayGlyph.bell,
                label: StringsFil.suggestToday,
                onTap: enabled ? () => onAsk(StringsFil.suggestToday) : null,
              ),
              _Suggestion(
                glyph: AlalayGlyph.pencil,
                label: StringsFil.suggestRemember,
                onTap: enabled ? onRemember : null,
              ),
              _Suggestion(
                glyph: AlalayGlyph.camera,
                label: StringsFil.suggestRead,
                onTap: enabled ? onRead : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One thing to try in the empty chat: a rounded card row.
class _Suggestion extends StatelessWidget {
  const _Suggestion({
    required this.glyph,
    required this.label,
    required this.onTap,
  });

  final AlalayGlyph glyph;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AlalayTheme.space8),
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AlalayTheme.radiusRow),
            side: BorderSide(color: colors.outlineSoft),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AlalayTheme.minButtonHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AlalayTheme.space16,
                  vertical: AlalayTheme.space12,
                ),
                child: Row(
                  children: [
                    AlalayIcon(glyph, color: colors.ink),
                    const SizedBox(width: AlalayTheme.space12),
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
