import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/chat_history_controller.dart';
import '../../../models/chat_session.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/alalay_icons.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/page_header.dart';

/// Opens Lai's history panel with one circle wave that grows out of the ☰
/// at [origin] (global position) and shrinks back into it on close; a plain
/// fade with reduced motion.
class LaiHistoryRoute extends PageRouteBuilder<void> {
  LaiHistoryRoute({required this.origin, super.settings})
    : super(
        opaque: false,
        barrierDismissible: true,
        barrierColor: AlalayTheme.scrim.withValues(alpha: 0.45),
        barrierLabel: StringsFil.isara,
        transitionDuration: AlalayTheme.motionSlow,
        reverseTransitionDuration: AlalayTheme.motionSlow,
        pageBuilder: (_, _, _) => LaiHistoryPanel(origin: origin),
        transitionsBuilder: (context, animation, _, child) {
          if (MediaQuery.disableAnimationsOf(context)) {
            return FadeTransition(opacity: animation, child: child);
          }
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return AnimatedBuilder(
            animation: curved,
            builder: (context, child) => ClipPath(
              clipper: _CircleReveal(origin, curved.value),
              child: child,
            ),
            child: child,
          );
        },
      );

  final Offset origin;
}

class _CircleReveal extends CustomClipper<Path> {
  const _CircleReveal(this.origin, this.t);

  final Offset origin;
  final double t;

  @override
  Path getClip(Size size) {
    // Far enough to reach the farthest corner from the ☰.
    final reach = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map((c) => (c - origin).distance).reduce(math.max);
    return Path()..addOval(Rect.fromCircle(center: origin, radius: reach * t));
  }

  @override
  bool shouldReclip(_CircleReveal old) => old.t != t || old.origin != origin;
}

/// Lai's history as a side panel: a dark header like the Lai page's
/// ("Lai", "Mga usapan", and ✕ exactly where the ☰ was), "Bagong usapan",
/// then the pinned, recent and archived chats. Each row's ⋯ offers I-pin,
/// Palitan ang pangalan, I-archive and Burahin (asked first, CC-03).
class LaiHistoryPanel extends StatefulWidget {
  const LaiHistoryPanel({super.key, this.origin = Offset.zero});

  /// The ☰ centre (global); the ✕ takes its place. Zero: top right.
  final Offset origin;

  @override
  State<LaiHistoryPanel> createState() => _LaiHistoryPanelState();
}

enum _RowAction { pin, rename, archive, delete }

class _LaiHistoryPanelState extends State<LaiHistoryPanel> {
  late final ChatHistoryController _c = context.read<ChatHistoryController>();

  /// The 64 dp tap slot around a 48 dp header disc (as in PageHeader).
  static const double _slotInset =
      (AlalayTheme.minButtonHeight - AlalayTheme.headerBar) / 2;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _c.load();
    });
  }

  Future<void> _newChat() async {
    await _c.startNew();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _open(ChatSession s) async {
    await _c.continueChat(s);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _more(ChatSession s, BuildContext rowContext) async {
    final colors = context.colors;
    final box = rowContext.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final at = box.localToGlobal(
      box.size.bottomRight(Offset.zero),
      ancestor: overlay,
    );
    PopupMenuItem<_RowAction> item(
      _RowAction value,
      AlalayGlyph glyph,
      String label, {
      bool danger = false,
    }) {
      final ink = danger ? colors.danger : colors.ink;
      return PopupMenuItem<_RowAction>(
        value: value,
        height: AlalayTheme.minButtonHeight,
        child: Row(
          children: [
            AlalayIcon(glyph, color: ink),
            const SizedBox(width: AlalayTheme.space16),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: ink),
              ),
            ),
          ],
        ),
      );
    }

    final chosen = await showMenu<_RowAction>(
      context: context,
      position: RelativeRect.fromLTRB(at.dx, at.dy, at.dx, at.dy),
      color: colors.card,
      surfaceTintColor: Colors.transparent,
      shadowColor: colors.shadow,
      elevation: AlalayTheme.elevationRaised * 4,
      constraints: const BoxConstraints(minWidth: AlalayTheme.menuMinWidth),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AlalayTheme.radiusCard),
        side: BorderSide(color: colors.outlineSoft),
      ),
      items: [
        item(
          _RowAction.pin,
          AlalayGlyph.pin,
          s.pinned ? StringsFil.alisinSaPin : StringsFil.iPin,
        ),
        item(
          _RowAction.rename,
          AlalayGlyph.pencil,
          StringsFil.palitanAngPangalan,
        ),
        item(
          _RowAction.archive,
          AlalayGlyph.archive,
          s.archived ? StringsFil.ibalik : StringsFil.iArchive,
        ),
        const PopupMenuDivider(),
        item(
          _RowAction.delete,
          AlalayGlyph.trash,
          StringsFil.burahin,
          danger: true,
        ),
      ],
    );
    if (!mounted) return;
    switch (chosen) {
      case _RowAction.pin:
        await _c.togglePin(s);
      case _RowAction.rename:
        final title = await showDialog<String>(
          context: context,
          builder: (_) => _RenameDialog(
            initial: s.title ?? StringsFil.dayTime(s.startedAt, _c.now),
          ),
        );
        if (title != null) await _c.rename(s, title);
      case _RowAction.archive:
        await _c.toggleArchive(s);
      case _RowAction.delete:
        await _c.askDelete(s);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ChatHistoryController>();
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final question = c.pendingQuestion;
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: AlalayTheme.headerScaleMax);
    final slot = math.max(
      AlalayTheme.minButtonHeight,
      scaler.scale(AlalayTheme.headerBar) + _slotInset * 2,
    );
    final safeTop = MediaQuery.paddingOf(context).top;
    // The panel's share of the space it actually has (not the window size,
    // which can differ, e.g. split screen).
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.min(
          box.maxWidth * AlalayTheme.historyPanelShare,
          AlalayTheme.historyPanelMax,
        );
        // Where the ☰ was, in the panel: the ✕ goes exactly there.
        final menu = widget.origin == Offset.zero
            ? Offset(
                box.maxWidth - (AlalayTheme.gutterWide - _slotInset) - slot / 2,
                safeTop + AlalayTheme.headerTop - _slotInset + slot / 2,
              )
            : widget.origin;
        final close = Offset(menu.dx - (box.maxWidth - width), menu.dy);
        final rowTop = math.max(0.0, close.dy - safeTop - slot / 2);
        final sections = <Widget>[
          if (c.pinned.isNotEmpty) ...[
            const _SectionLabel(
              icon: AlalayGlyph.pin,
              label: StringsFil.nakaPin,
            ),
            for (final s in c.pinned) _row(c, s),
          ],
          const _SectionLabel(
            icon: AlalayGlyph.clock,
            label: StringsFil.kamakailan,
          ),
          if (c.failed || (!c.loading && c.recent.isEmpty))
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AlalayTheme.space12,
                vertical: AlalayTheme.space8,
              ),
              child: Text(
                c.failed ? StringsFil.historyFailed : StringsFil.emptyUsapan,
                style: text.bodyMedium?.copyWith(color: colors.inkMuted),
              ),
            ),
          for (final s in c.recent) _row(c, s),
          if (c.archived.isNotEmpty) ...[
            const _Rule(),
            _ArchiveToggle(
              count: c.archived.length,
              open: c.archiveOpen,
              onTap: c.toggleArchiveSection,
            ),
            if (c.archiveOpen)
              for (final s in c.archived) _row(c, s),
          ],
        ];
        final panel = Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: width,
            height: double.infinity,
            child: Material(
              // The page colour, darker than a card, like the chat behind.
              color: colors.background,
              elevation: AlalayTheme.elevationRaised * 4,
              shadowColor: colors.shadow,
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      MediaQuery(
                        data: MediaQuery.of(context)
                            .copyWith(textScaler: scaler),
                        child: HeaderSurface(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              AlalayTheme.gutterWide - _slotInset,
                              rowTop,
                              width - close.dx + slot / 2,
                              AlalayTheme.headerCurve + AlalayTheme.space16,
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(minHeight: slot),
                              child: Row(
                                children: [
                                  // A plain gray line icon, no disc.
                                  const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: AlalayTheme.space8,
                                    ),
                                    child: AlalayIcon(
                                      AlalayGlyph.history,
                                      size: AlalayTheme.historyGlyph,
                                      color: AlalayTheme.historyIcon,
                                    ),
                                  ),
                                  const SizedBox(width: AlalayTheme.space8),
                                  Expanded(
                                    child: Text(
                                      StringsFil.laiHistory,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.titleLarge?.copyWith(
                                        color: AlalayTheme.onPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      _NewChatRow(onTap: _newChat),
                      const _Rule(),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(
                            AlalayTheme.space8,
                            0,
                            AlalayTheme.space8,
                            AlalayTheme.space16,
                          ),
                          children: sections,
                        ),
                      ),
                      SizedBox(height: MediaQuery.paddingOf(context).bottom),
                    ],
                  ),
                  // ✕ in the ☰'s place, so the panel closes back into it.
                  Positioned(
                    left: close.dx - slot / 2,
                    top: close.dy - slot / 2,
                    width: slot,
                    height: slot,
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(textScaler: scaler),
                      child: HeaderDisc(
                        icon: AlalayGlyph.close,
                        label: StringsFil.isara,
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        // Burahin asks over the whole screen, centred on it rather than on
        // the panel, so Oo / Hindi are never cut off (CC-03).
        return Stack(
          children: [
            panel,
            if (question != null)
              ConfirmOverlay(
                question: question,
                onYes: c.confirmDelete,
                onNo: c.cancelDelete,
              ),
          ],
        );
      },
    );
  }

  Widget _row(ChatHistoryController c, ChatSession s) => _SessionRow(
    session: s,
    now: c.now,
    open: s.id == c.openSessionId,
    onTap: () => _open(s),
    onMore: (rowContext) => _more(s, rowContext),
  );
}

/// A thin divider between the panel's parts.
class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AlalayTheme.gutter,
      vertical: AlalayTheme.space8,
    ),
    child: Divider(height: 1, thickness: 1, color: context.colors.divider),
  );
}

/// "+ Bagong usapan": a yellow disc and the label, one compact row.
class _NewChatRow extends StatelessWidget {
  const _NewChatRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AlalayTheme.space8,
      AlalayTheme.space8,
      AlalayTheme.space8,
      0,
    ),
    child: Semantics(
      button: true,
      label: StringsFil.bagongUsapan,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusRow),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AlalayTheme.minButtonHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AlalayTheme.space12,
            ),
            child: Row(
              children: [
                Container(
                  width: AlalayTheme.panelActionDisc,
                  height: AlalayTheme.panelActionDisc,
                  decoration: const BoxDecoration(
                    color: AlalayTheme.accent,
                    shape: BoxShape.circle,
                  ),
                  child: const AlalayIcon(
                    AlalayGlyph.plus,
                    size: AlalayTheme.panelActionGlyph,
                    color: AlalayTheme.onAccent,
                  ),
                ),
                const SizedBox(width: AlalayTheme.space12),
                Expanded(
                  child: Text(
                    StringsFil.bagongUsapan,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// A small section heading with its icon ("Naka-pin", "Kamakailan").
class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.icon, required this.label});

  final AlalayGlyph icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.inkMuted;
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AlalayTheme.space12,
          AlalayTheme.space16,
          AlalayTheme.space12,
          AlalayTheme.space8,
        ),
        child: Row(
          children: [
            AlalayIcon(icon, size: AlalayTheme.space16, color: muted),
            const SizedBox(width: AlalayTheme.space8),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Naka-archive (n)": folds the archived chats open or shut.
class _ArchiveToggle extends StatelessWidget {
  const _ArchiveToggle({
    required this.count,
    required this.open,
    required this.onTap,
  });

  final int count;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.inkMuted;
    final label = StringsFil.archivedCount(count);
    return Semantics(
      button: true,
      expanded: open,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusRow),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AlalayTheme.minButtonHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AlalayTheme.space12,
            ),
            child: Row(
              children: [
                AlalayIcon(AlalayGlyph.archive, color: muted),
                const SizedBox(width: AlalayTheme.space12),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: muted),
                  ),
                ),
                AlalayIcon(
                  open ? AlalayGlyph.chevronUp : AlalayGlyph.chevronDown,
                  color: muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Palitan ang pangalan": the chat's name in a box, I-save or Kanselahin.
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AlertDialog(
      scrollable: true,
      backgroundColor: colors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AlalayTheme.radiusCardLg),
      ),
      title: const Text(StringsFil.palitanAngPangalan),
      content: TextField(
        controller: _name,
        autofocus: true,
        maxLength: ChatSession.maxTitle,
        textInputAction: TextInputAction.done,
        onSubmitted: (v) => Navigator.of(context).pop(v),
        decoration: InputDecoration(
          labelText: StringsFil.bagongPangalan,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AlalayTheme.radiusSm),
          ),
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(0, AlalayTheme.minButtonHeight),
            foregroundColor: colors.ink,
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(StringsFil.kanselahin),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, AlalayTheme.minButtonHeight),
            backgroundColor: AlalayTheme.accent,
            foregroundColor: AlalayTheme.onAccent,
          ),
          onPressed: () => Navigator.of(context).pop(_name.text),
          child: const Text(StringsFil.saveLabel),
        ),
      ],
    );
  }
}

/// One past chat: its title (first thing said, or the date) and when it
/// last moved; the open chat has a rounded highlight. ⋯ opens the menu.
class _SessionRow extends StatelessWidget {
  const _SessionRow({
    required this.session,
    required this.now,
    required this.open,
    required this.onTap,
    required this.onMore,
  });

  final ChatSession session;
  final DateTime now;
  final bool open;
  final VoidCallback onTap;
  final void Function(BuildContext rowContext) onMore;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final ink = open ? colors.onAccentSoft : colors.ink;
    final title = session.title ?? StringsFil.dayTime(session.startedAt, now);
    final when = [
      if (open) StringsFil.openNow,
      StringsFil.dayTime(session.lastAt, now),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: AlalayTheme.space4),
      child: Material(
        color: open ? colors.accentSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusRow),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                selected: open,
                label: '$title. $when',
                excludeSemantics: true,
                child: InkWell(
                  onTap: onTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AlalayTheme.minButtonHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AlalayTheme.space12,
                        AlalayTheme.space8,
                        0,
                        AlalayTheme.space8,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyLarge?.copyWith(color: ink),
                          ),
                          Text(
                            when,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall?.copyWith(
                              color: open ? ink : colors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Builder(
              builder: (rowContext) => IconButton(
                tooltip: StringsFil.moreActions,
                constraints: const BoxConstraints(
                  minWidth: AlalayTheme.minButtonHeight,
                  minHeight: AlalayTheme.minButtonHeight,
                ),
                onPressed: () => onMore(rowContext),
                icon: AlalayIcon(
                  AlalayGlyph.more,
                  strokeWidth: AlalayTheme.moreStroke,
                  color: open ? ink : colors.inkMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
