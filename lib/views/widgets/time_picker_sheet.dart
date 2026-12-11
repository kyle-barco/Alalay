import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';
import 'alalay_time_picker.dart';

/// Opens a senior-friendly wheel time picker dialog (SU-04, SU-05, SE-01).
///
/// Wraps [AlalayTimePicker] in a scrollable dialog so it remains usable on
/// compact screens and at large calibrated text sizes (NF-07) without text
/// input or soft-keyboard resize issues.
Future<TimeOfDay?> showAlalayTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
}) {
  return showDialog<TimeOfDay>(
    context: context,
    builder: (_) => _AlalayTimePickerDialog(initialTime: initialTime),
  );
}

class _AlalayTimePickerDialog extends StatefulWidget {
  const _AlalayTimePickerDialog({required this.initialTime});

  final TimeOfDay initialTime;

  @override
  State<_AlalayTimePickerDialog> createState() =>
      _AlalayTimePickerDialogState();
}

class _AlalayTimePickerDialogState extends State<_AlalayTimePickerDialog> {
  late TimeOfDay _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialTime;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(AlalayTheme.space16),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AlalayTheme.gutter),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AlalayTimePicker(
              initialTime: _selected,
              onChanged: (time) => setState(() => _selected = time),
            ),
            const SizedBox(height: AlalayTheme.space20),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(_selected),
              child: const Text(StringsFil.saveLabel),
            ),
            const SizedBox(height: AlalayTheme.space12),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(StringsFil.dateNo),
            ),
          ],
        ),
      ),
    );
  }
}
