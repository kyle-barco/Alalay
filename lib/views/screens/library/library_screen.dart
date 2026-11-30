import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/library_controller.dart';
import '../../../models/medicine.dart';
import '../../../models/memory.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/icon_disc.dart';
import '../../widgets/list_row.dart';
import '../../widgets/lock_gate.dart';
import '../../widgets/page_header.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/motion/phase_switcher.dart';

/// The Library: everything saved, newest first by day, with a search field
/// and category chips (Library-Light.png). Tap a row to change or delete it.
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
    MemoryCategory.itemLocation => Icons.visibility_outlined,
    MemoryCategory.homeCheck => Icons.door_front_door_outlined,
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
            trailing: !c.locked && c.canRelock
                ? HeaderDisc(
                    icon: Icons.lock_outline,
                    label: StringsFil.lockNow,
                    onTap: c.relock,
                  )
                : null,
            footer: c.locked ? null : _SearchField(c: c),
          ),
          Expanded(
            child: PhaseSwitcher(
              child: c.locked
                  ? LockGate(
                      key: const ValueKey('locked'),
                      showFingerprint: c.canUseFingerprint,
                      onFingerprint: c.unlockWithFingerprint,
                      onPin: c.unlockWithPin,
                    )
                  : _LibraryBody(key: const ValueKey('open'), c: c),
            ),
          ),
        ],
      ),
    );
  }
}

/// White pill search field with a yellow mic (Library-Light.png).
class _SearchField extends StatefulWidget {
  const _SearchField({required this.c});

  final LibraryController c;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A voice search sets the query in the controller; show it here.
    if (_text.text != widget.c.query) {
      _text.value = TextEditingValue(
        text: widget.c.query,
        selection: TextSelection.collapsed(offset: widget.c.query.length),
      );
    }
    final radius = BorderRadius.circular(AlalayTheme.radiusPill);
    return TextField(
      controller: _text,
      onChanged: widget.c.setQuery,
      textInputAction: TextInputAction.search,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: InputDecoration(
        hintText: StringsFil.searchHint,
        fillColor: AlalayTheme.surface,
        prefixIcon: const Icon(Icons.search, size: 22),
        suffixIcon: Semantics(
          button: true,
          label: StringsFil.searchByVoice,
          excludeSemantics: true,
          child: InkResponse(
            onTap: widget.c.voiceSearch,
            radius: AlalayTheme.minButtonHeight / 2,
            child: const Padding(
              // The padding is inside the tap area, so the target is 52 dp.
              padding: EdgeInsets.all(AlalayTheme.space8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AlalayTheme.accent,
                  shape: BoxShape.circle,
                ),
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(Icons.mic_none, size: 20),
                ),
              ),
            ),
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          vertical: AlalayTheme.space12,
        ),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _LibraryBody extends StatelessWidget {
  const _LibraryBody({super.key, required this.c});

  final LibraryController c;

  @override
  Widget build(BuildContext context) {
    final pending = c.pendingQuestion;
    final list = ListView(
      padding: const EdgeInsets.fromLTRB(
        AlalayTheme.gutterWide,
        AlalayTheme.space8,
        AlalayTheme.gutterWide,
        AlalayTheme.gutter,
      ),
      children: [
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final cat in const <MemoryCategory?>[
                null,
                MemoryCategory.itemLocation,
                MemoryCategory.medicineLog,
                MemoryCategory.homeCheck,
                MemoryCategory.conversationNote,
                MemoryCategory.personalInfo,
                MemoryCategory.document,
              ])
                Padding(
                  padding: const EdgeInsets.only(right: AlalayTheme.space8),
                  child: PillChip(
                    label: StringsFil.chipLabel(cat),
                    selected: c.filter == cat,
                    onTap: () => c.setFilter(cat),
                  ),
                ),
            ],
          ),
        ),
        CaptionView(
          text: c.caption,
          speaking: c.isSpeaking,
          onRepeat: c.repeatCaption,
          onSlower: c.repeatSlower,
        ),
        if (c.loaded && c.isEmpty) _Empty(text: ReplyTemplates.libraryEmpty),
        if (c.nothingMatches) const _Empty(text: StringsFil.noSearchMatch),
        for (final section in c.sections) ...[
          _Heading(section.label),
          for (final m in section.memories)
            ListRow(
              icon: LibraryScreen.categoryIcon(m.category),
              title: LibraryController.titleOf(m),
              subtitle: LibraryController.detailOf(m),
              trailing: TagPill(label: StringsFil.chipLabel(m.category)),
              semanticLabel:
                  '${LibraryController.titleOf(m)}. '
                  '${LibraryController.detailOf(m)}. '
                  '${StringsFil.chipLabel(m.category)}. ${StringsFil.iEdit}',
              onTap: c.pending == null
                  ? () =>
                        Navigator.of(context)
                            .pushNamed(AppRoutes.memoryEdit, arguments: m)
                  : null,
            ),
        ],
        if (c.visibleSchedules.isNotEmpty) ...[
          const _Heading(StringsFil.libraryMedicines),
          for (final m in c.visibleSchedules) _MedicineRow(medicine: m),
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

/// Small day label ("Ngayon", "Kahapon") above a group of rows.
class _Heading extends StatelessWidget {
  const _Heading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: AlalayTheme.space16,
      bottom: AlalayTheme.space4,
    ),
    child: Semantics(
      header: true,
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: AlalayTheme.inkMuted),
      ),
    ),
  );
}

class _MedicineRow extends StatelessWidget {
  const _MedicineRow({required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context) {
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
    return ListRow(
      icon: Icons.medication_outlined,
      title: medicine.name,
      subtitle: '$times · $until',
      trailing: const TagPill(label: StringsFil.chipGamot),
    );
  }
}
