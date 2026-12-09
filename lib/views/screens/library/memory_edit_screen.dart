import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/library_controller.dart';
import '../../../models/memory.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/chat_bubbles.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/lock_gate.dart';
import '../../widgets/page_header.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/alalay_icons.dart';

/// Full-page edit of one saved memory (MemoryEdit-Light.png). Nothing is
/// written until the senior answers "Oo" to the repeat-back question.
class MemoryEditScreen extends StatefulWidget {
  const MemoryEditScreen({super.key, required this.memory});

  final Memory memory;

  @override
  State<MemoryEditScreen> createState() => _MemoryEditScreenState();
}

class _MemoryEditScreenState extends State<MemoryEditScreen> {
  /// The categories a senior can move a memory between; documents come from
  /// Basahin and stay documents.
  static const List<MemoryCategory> _types = [
    MemoryCategory.itemLocation,
    MemoryCategory.homeCheck,
    MemoryCategory.medicineLog,
    MemoryCategory.conversationNote,
    MemoryCategory.personalInfo,
  ];

  late final TextEditingController _item = TextEditingController(
    text: widget.memory.item ?? '',
  );
  late final TextEditingController _detail = TextEditingController(
    text: _isLocation(widget.memory.category)
        ? widget.memory.place ?? ''
        : widget.memory.content ?? '',
  );
  late MemoryCategory _category = widget.memory.category;

  static bool _isLocation(MemoryCategory c) => c == MemoryCategory.itemLocation;

  @override
  void dispose() {
    _item.dispose();
    _detail.dispose();
    super.dispose();
  }

  Future<void> _save(LibraryController c) async {
    final detail = _detail.text.trim();
    await c.requestEdit(
      widget.memory,
      item: _item.text.trim(),
      place: _isLocation(_category) ? detail : null,
      content: _isLocation(_category) ? null : detail,
      category: _category == widget.memory.category ? null : _category,
    );
  }

  Future<void> _yes(LibraryController c) async {
    await c.confirm();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<LibraryController>();
    final text = Theme.of(context).textTheme;
    final m = widget.memory;
    final pending = c.pendingQuestion;
    final canEditType = m.category != MemoryCategory.document;
    Widget label(String s) => Padding(
      padding: const EdgeInsets.only(
        top: AlalayTheme.space20,
        bottom: AlalayTheme.space8,
      ),
      child: Text(s, style: text.titleSmall),
    );
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: StringsFil.memoryTitle,
            heading: c.locked
                ? StringsFil.lockedTitle
                : LibraryController.titleOf(m),
            subtitle: c.locked
                ? StringsFil.lockSubtitle
                : '${StringsFil.chipLabel(m.category)} · '
                      '${StringsFil.clockLabel(m.createdAt)}',
          ),
          Expanded(
            child: c.locked
                ? LockGate(
                    showFingerprint: c.canUseFingerprint,
                    onFingerprint: c.unlockWithFingerprint,
                    onPin: c.unlockWithPin,
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AlalayTheme.gutterWide,
                    ),
                    children: [
                      label(StringsFil.fieldItem),
                      TextField(
                        controller: _item,
                        style: text.bodyLarge,
                        textInputAction: TextInputAction.next,
                      ),
                      label(
                        _isLocation(_category)
                            ? StringsFil.fieldWhere
                            : StringsFil.fieldContent,
                      ),
                      TextField(
                        controller: _detail,
                        style: text.bodyLarge,
                        minLines: 1,
                        maxLines: 4,
                      ),
                      if (canEditType) ...[
                        label(StringsFil.fieldType),
                        Wrap(
                          spacing: AlalayTheme.space8,
                          children: [
                            for (final t in _types)
                              PillChip(
                                label: StringsFil.chipLabel(t),
                                selected: _category == t,
                                onTap: () => setState(() => _category = t),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: AlalayTheme.space20),
                      const NoteBox(
                        icon: AlalayGlyph.lock,
                        text: StringsFil.itemsNotShared,
                      ),
                      const SizedBox(height: AlalayTheme.space20),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AlalayTheme.gutterWide,
              AlalayTheme.space8,
              AlalayTheme.gutterWide,
              AlalayTheme.space8,
            ),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (pending != null)
                    ConfirmCard(
                      question: pending,
                      onYes: () => _yes(c),
                      onNo: c.cancel,
                    )
                  else ...[
                    ElevatedButton(
                      onPressed: () => _save(c),
                      child: const Text(StringsFil.saveLabel),
                    ),
                    // Destructive: red text, and "Oo" is asked first.
                    TextButton(
                      onPressed: () => c.requestDelete(m),
                      style: TextButton.styleFrom(
                        foregroundColor: context.colors.danger,
                      ),
                      child: const Text(
                        StringsFil.burahinIto,
                        style: TextStyle(decoration: TextDecoration.underline),
                      ),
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
