import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/library_controller.dart';
import '../../../models/medicine.dart';
import '../../../models/memory.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/icon_disc.dart';
import '../../widgets/lock_gate.dart';
import '../../widgets/page_header.dart';

/// The Library: everything saved, grouped by category, newest first, in
/// large text. Each memory can be changed or deleted after "Oo".
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  static String categoryLabel(MemoryCategory c) => switch (c) {
    MemoryCategory.itemLocation => StringsFil.catItemLocation,
    MemoryCategory.homeCheck => StringsFil.catHomeCheck,
    MemoryCategory.medicineLog => StringsFil.catMedicineLog,
    MemoryCategory.conversationNote => StringsFil.catConversationNote,
    MemoryCategory.personalInfo => StringsFil.catPersonalInfo,
    MemoryCategory.document => StringsFil.catDocument,
  };

  static IconData categoryIcon(MemoryCategory c) => switch (c) {
    MemoryCategory.itemLocation => Icons.inventory_2_outlined,
    MemoryCategory.homeCheck => Icons.home_outlined,
    MemoryCategory.medicineLog => Icons.medication_outlined,
    MemoryCategory.conversationNote => Icons.chat_bubble_outline,
    MemoryCategory.personalInfo => Icons.person_outline,
    MemoryCategory.document => Icons.description_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.watch<LibraryController>();
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: c.locked ? StringsFil.libraryTitle : '',
            heading: c.locked
                ? StringsFil.lockedTitle
                : StringsFil.libraryTitle,
            subtitle: c.locked
                ? StringsFil.lockSubtitle
                : StringsFil.librarySubtitle,
            showBack: false,
          ),
          Expanded(
            child: c.locked
                ? LockGate(
                    showFingerprint: c.canUseFingerprint,
                    onFingerprint: c.unlockWithFingerprint,
                    onPin: c.unlockWithPin,
                  )
                : _LibraryBody(c: c),
          ),
        ],
      ),
    );
  }
}

class _LibraryBody extends StatelessWidget {
  const _LibraryBody({required this.c});

  final LibraryController c;

  @override
  Widget build(BuildContext context) {
    final pending = c.pendingQuestion;
    final list = ListView(
      padding: const EdgeInsets.fromLTRB(
        AlalayTheme.gutter,
        AlalayTheme.space8,
        AlalayTheme.gutter,
        AlalayTheme.gutter,
      ),
      children: [
        CaptionView(
          text: c.caption,
          speaking: c.isSpeaking,
          onRepeat: c.repeatCaption,
          onSlower: c.repeatSlower,
        ),
        if (c.loaded && c.isEmpty) _Empty(text: ReplyTemplates.libraryEmpty),
        for (final category in LibraryController.categoryOrder)
          if (c.groups[category]?.isNotEmpty ?? false) ...[
            _Heading(LibraryScreen.categoryLabel(category)),
            for (final m in c.groups[category]!)
              _MemoryRow(
                memory: m,
                c: c,
                icon: LibraryScreen.categoryIcon(category),
              ),
          ],
        if (c.schedules.isNotEmpty) ...[
          const _Heading(StringsFil.libraryMedicines),
          for (final m in c.schedules) _MedicineCard(medicine: m),
        ],
        // Room for the raised Lai button of the tab bar.
        const SizedBox(height: AlalayTheme.laiRaise),
      ],
    );
    if (pending == null) return list;
    // The question stays in view wherever the senior scrolled to.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PinnedConfirm(question: pending, onYes: c.confirm, onNo: c.cancel),
        Expanded(child: list),
      ],
    );
  }
}

/// Empty state: a soft disc and the spoken explanation in words.
class _Empty extends StatelessWidget {
  const _Empty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AlalayTheme.space24),
    child: Column(
      children: [
        const IconDisc(icon: Icons.bookmark_border, soft: true),
        const SizedBox(height: AlalayTheme.space16),
        Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    ),
  );
}

/// Small grey group label ("Gamit", "Gamot") above the rows.
class _Heading extends StatelessWidget {
  const _Heading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: AlalayTheme.space20,
      bottom: AlalayTheme.space8,
    ),
    child: Semantics(
      header: true,
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: AlalayTheme.inkSubtle),
      ),
    ),
  );
}

/// One saved memory (Library in the refs): white icon disc, the memory, when
/// it was saved, a category tag, then I-edit and Burahin.
class _MemoryRow extends StatelessWidget {
  const _MemoryRow({required this.memory, required this.c, required this.icon});

  final Memory memory;
  final LibraryController c;
  final IconData icon;

  Future<void> _edit(BuildContext context) async {
    final result =
        await showDialog<({String? item, String? place, String? content})>(
          context: context,
          builder: (_) => _EditDialog(memory: memory),
        );
    if (result != null) {
      await c.requestEdit(
        memory,
        item: result.item,
        place: result.place,
        content: result.content,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final at = memory.createdAt;
    final idle = c.pending == null;
    return Card(
      margin: const EdgeInsets.only(bottom: AlalayTheme.space12),
      child: Padding(
        padding: const EdgeInsets.all(AlalayTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconDisc(icon: icon, soft: true, size: AlalayTheme.headerBar),
                const SizedBox(width: AlalayTheme.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ReplyTemplates.describe(memory),
                        style: text.titleMedium,
                      ),
                      const SizedBox(height: AlalayTheme.space4),
                      Text(
                        '${StringsFil.savedOn}: ${ReplyTemplates.dayName(at)}, '
                        '${ReplyTemplates.clockPhrase(at)}',
                        style: text.bodySmall?.copyWith(
                          color: AlalayTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AlalayTheme.space12),
            Wrap(
              spacing: AlalayTheme.space8,
              runSpacing: AlalayTheme.space8,
              children: [
                PillButton(
                  icon: Icons.edit_outlined,
                  label: StringsFil.iEdit,
                  onPressed: idle ? () => _edit(context) : null,
                ),
                // Destructive: red text and icon, and "Oo" is asked first.
                Theme(
                  data: Theme.of(context).copyWith(
                    outlinedButtonTheme: OutlinedButtonThemeData(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AlalayTheme.danger,
                        backgroundColor: AlalayTheme.surface,
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                  child: PillButton(
                    icon: Icons.delete_outline,
                    label: StringsFil.burahin,
                    onPressed: idle ? () => c.requestDelete(memory) : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.memory});

  final Memory memory;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final TextEditingController _item = TextEditingController(
    text: widget.memory.item ?? '',
  );
  late final TextEditingController _place = TextEditingController(
    text: widget.memory.place ?? '',
  );
  late final TextEditingController _content = TextEditingController(
    text: widget.memory.content ?? '',
  );

  bool get _hasPlace => widget.memory.category == MemoryCategory.itemLocation;

  @override
  void dispose() {
    _item.dispose();
    _place.dispose();
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget field(TextEditingController c, String label) => Padding(
      padding: const EdgeInsets.only(bottom: AlalayTheme.space12),
      child: TextField(
        controller: c,
        style: text.bodyLarge,
        minLines: 1,
        maxLines: 4,
        decoration: InputDecoration(labelText: label),
      ),
    );
    return AlertDialog(
      title: const Text(StringsFil.editMemory),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            field(_item, StringsFil.fieldItem),
            if (_hasPlace) field(_place, StringsFil.fieldPlace),
            if (!_hasPlace) field(_content, StringsFil.fieldContent),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(StringsFil.kanselahin),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop((
            item: _item.text.trim(),
            place: _hasPlace ? _place.text.trim() : null,
            content: _hasPlace ? null : _content.text.trim(),
          )),
          child: const Text(StringsFil.saveLabel),
        ),
      ],
    );
  }
}

class _MedicineCard extends StatelessWidget {
  const _MedicineCard({required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final times = medicine.times
        .map(
          (t) => ReplyTemplates.clockPhrase(
            DateTime(2000, 1, 1, t.hour, t.minute),
          ),
        )
        .join(', ');
    final end = medicine.endDate;
    final until = end == null
        ? StringsFil.maintenance
        : '${medicine.durationDays} ${StringsFil.daysSuffix}, '
              '${StringsFil.hanggang} ${ReplyTemplates.monthDay(end)}';
    return Card(
      margin: const EdgeInsets.only(bottom: AlalayTheme.space12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(AlalayTheme.space16),
        leading: const IconDisc(
          icon: Icons.medication_outlined,
          soft: true,
          size: AlalayTheme.headerBar,
        ),
        title: Text(medicine.name, style: text.titleMedium),
        subtitle: Text('$times\n$until', style: text.bodySmall),
      ),
    );
  }
}
