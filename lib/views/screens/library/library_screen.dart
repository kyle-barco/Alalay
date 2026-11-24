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
import '../../widgets/lock_gate.dart';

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

  @override
  Widget build(BuildContext context) {
    final c = context.watch<LibraryController>();
    return Scaffold(
      appBar: AppBar(title: const Text(StringsFil.libraryTitle)),
      body: SafeArea(
        child: c.locked
            ? LockGate(
                showFingerprint: c.canUseFingerprint,
                onFingerprint: c.unlockWithFingerprint,
                onPin: c.unlockWithPin,
              )
            : _LibraryBody(c: c),
      ),
    );
  }
}

class _LibraryBody extends StatelessWidget {
  const _LibraryBody({required this.c});

  final LibraryController c;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final pending = c.pendingQuestion;
    final list = ListView(
      padding: const EdgeInsets.all(AlalayTheme.gutter),
      children: [
        CaptionView(
          text: c.caption,
          speaking: c.isSpeaking,
          onRepeat: c.repeatCaption,
          onSlower: c.repeatSlower,
        ),
        if (c.caption.isNotEmpty) const SizedBox(height: 16),
        if (c.loaded && c.isEmpty)
          Text(ReplyTemplates.libraryEmpty, style: text.bodyLarge),
        for (final category in LibraryController.categoryOrder)
          if (c.groups[category]?.isNotEmpty ?? false) ...[
            _Heading(LibraryScreen.categoryLabel(category)),
            for (final m in c.groups[category]!) _MemoryCard(memory: m, c: c),
          ],
        if (c.schedules.isNotEmpty) ...[
          const _Heading(StringsFil.libraryMedicines),
          for (final m in c.schedules) _MedicineCard(medicine: m),
        ],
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

class _Heading extends StatelessWidget {
  const _Heading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(label, style: Theme.of(context).textTheme.headlineSmall),
    ),
  );
}

class _MemoryCard extends StatelessWidget {
  const _MemoryCard({required this.memory, required this.c});

  final Memory memory;
  final LibraryController c;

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
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(ReplyTemplates.describe(memory), style: text.titleLarge),
            const SizedBox(height: 6),
            Text(
              '${StringsFil.savedOn}: ${ReplyTemplates.dayName(at)}, '
              '${ReplyTemplates.clockPhrase(at)}',
              style: text.bodyMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, AlalayTheme.minButtonHeight),
                  ),
                  icon: const Icon(Icons.edit),
                  label: const Text(StringsFil.iEdit),
                  onPressed: c.pending == null ? () => _edit(context) : null,
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AlalayTheme.danger,
                    side: const BorderSide(color: AlalayTheme.danger, width: 3),
                    minimumSize: const Size(0, AlalayTheme.minButtonHeight),
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text(StringsFil.burahin),
                  onPressed: c.pending == null
                      ? () => c.requestDelete(memory)
                      : null,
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
      padding: const EdgeInsets.only(bottom: 12),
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
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: const Icon(Icons.medication, size: 36),
        title: Text(medicine.name, style: text.titleLarge),
        subtitle: Text('$times\n$until', style: text.bodyLarge),
      ),
    );
  }
}
