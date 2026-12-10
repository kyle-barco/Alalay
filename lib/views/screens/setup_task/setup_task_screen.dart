import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/setup_task_controller.dart';
import '../../../models/app_settings.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/page_header.dart';
import 'task_bodies.dart';

/// One Home setup card's task on its own screen: the spoken prompt with its
/// caption, the form moved from the old Setup, and a Tapos button. Pops with
/// `true` once the task is saved; Back saves nothing.
class SetupTaskScreen extends StatefulWidget {
  const SetupTaskScreen({super.key, required this.task});

  final SetupTask task;

  @override
  State<SetupTaskScreen> createState() => _SetupTaskScreenState();
}

class _SetupTaskScreenState extends State<SetupTaskScreen> {
  late final SetupTaskController _c = context.read<SetupTaskController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _c.open(widget.task);
    });
  }

  static String headingFor(SetupTask task) => switch (task) {
    SetupTask.medicines => StringsFil.setupHeadMedicines,
    SetupTask.family => StringsFil.setupHeadFamily,
    SetupTask.practice => StringsFil.setupHeadPractice,
    SetupTask.phoneLock => StringsFil.setupHeadPhone,
  };

  static String? subtitleFor(SetupTask task) => switch (task) {
    SetupTask.family => StringsFil.setupSubFamily,
    SetupTask.practice => StringsFil.setupSubPractice,
    _ => null,
  };

  Future<void> _finish() async {
    final navigator = Navigator.of(context);
    if (await _c.finish()) navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupTaskController>();
    final ready = c.active == widget.task && !c.loading;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final header = PageHeader(
      title: StringsFil.setupTasksTitle,
      heading: headingFor(widget.task),
      subtitle: subtitleFor(widget.task),
    );
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && result != true) _c.close();
      },
      child: Scaffold(
        body: Column(
          children: [
            if (!keyboardOpen) header,
            Expanded(
              key: const ValueKey('setup_task_scroll'),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (keyboardOpen) header,
                    Padding(
                      key: const ValueKey('setup_task_body'),
                      padding: const EdgeInsets.all(AlalayTheme.gutter),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // The task's instruction stays on the page (not in
                          // Lai's floating message, which goes away).
                          CaptionView(
                            text: c.caption,
                            speaking: c.isSpeaking,
                            action: c.captionAction,
                            onTap: c.tapCaption,
                          ),
                          const SizedBox(height: AlalayTheme.space20),
                          if (ready)
                            switch (widget.task) {
                              SetupTask.medicines => const MedicinesTaskBody(),
                              SetupTask.family => const FamilyTaskBody(),
                              SetupTask.practice => const PracticeTaskBody(),
                              SetupTask.phoneLock => const PhoneLockTaskBody(),
                            }
                          else
                            const Center(child: CircularProgressIndicator()),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!keyboardOpen)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.background,
                  border: Border(top: BorderSide(color: context.colors.card)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AlalayTheme.gutter,
                      AlalayTheme.space12,
                      AlalayTheme.gutter,
                      AlalayTheme.space12,
                    ),
                    child: ElevatedButton(
                      onPressed: ready && c.canFinish ? _finish : null,
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(StringsFil.taposNa, maxLines: 1),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
