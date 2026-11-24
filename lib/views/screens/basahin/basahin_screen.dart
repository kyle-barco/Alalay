import 'package:camera/camera.dart' show CameraPreview;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/basahin_controller.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/highlighted_text.dart';
import '../../widgets/urgent_alert_sheet.dart';

/// Basahin: point the camera at printed text, capture, and hear it read
/// aloud with large highlighted captions. Works without internet.
class BasahinScreen extends StatefulWidget {
  const BasahinScreen({super.key});

  @override
  State<BasahinScreen> createState() => _BasahinScreenState();
}

class _BasahinScreenState extends State<BasahinScreen> {
  late final BasahinController _c = context.read<BasahinController>();
  final TextEditingController _question = TextEditingController();
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _c.start();
    });
  }

  @override
  void dispose() {
    _c.removeListener(_onChange);
    _c.stop();
    _question.dispose();
    super.dispose();
  }

  /// Shows the call buttons as soon as urgent words are detected.
  void _onChange() {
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

  Future<void> _askTyped() async {
    final q = _question.text;
    _question.clear();
    FocusScope.of(context).unfocus();
    await _c.ask(q);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<BasahinController>();
    return Scaffold(
      appBar: AppBar(title: const Text(StringsFil.basahinTitle)),
      body: SafeArea(
        child: switch (c.phase) {
          BasahinPhase.aiming => _Aiming(c: c),
          BasahinPhase.recognizing => const _Recognizing(),
          BasahinPhase.showing => _Showing(
            c: c,
            question: _question,
            onAskTyped: _askTyped,
          ),
        },
      ),
    );
  }
}

class _Aiming extends StatelessWidget {
  const _Aiming({required this.c});

  final BasahinController c;

  @override
  Widget build(BuildContext context) {
    final camera = c.cameraController;
    // The capture button stays at the bottom; the preview, caption and
    // other buttons scroll above it, so nothing overflows at any text size.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => ListView(
              padding: EdgeInsets.zero,
              children: [
                Container(
                  height: box.maxHeight * 0.6,
                  color: AlalayTheme.ink,
                  alignment: Alignment.center,
                  child: c.cameraReady && camera != null
                      ? CameraPreview(camera)
                      : Padding(
                          padding: const EdgeInsets.all(AlalayTheme.gutter),
                          child: Text(
                            c.cameraFailed
                                ? StringsFil.noCamera
                                : StringsFil.reading,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(color: AlalayTheme.onPrimary),
                          ),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AlalayTheme.gutter),
                  child: _AimingControls(c: c),
                ),
              ],
            ),
          ),
        ),
        Material(
          color: AlalayTheme.background,
          elevation: 8,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AlalayTheme.gutter,
              12,
              AlalayTheme.gutter,
              12,
            ),
            child: ElevatedButton.icon(
              key: const ValueKey('basahin-capture'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(72),
              ),
              icon: const Icon(
                Icons.document_scanner,
                color: AlalayTheme.onPrimary,
              ),
              label: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(StringsFil.basahinCapture, maxLines: 1),
              ),
              onPressed: c.cameraReady ? c.capture : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _AimingControls extends StatelessWidget {
  const _AimingControls({required this.c});

  final BasahinController c;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CaptionView(
          text: c.caption.isNotEmpty ? c.caption : ReplyTemplates.basahinIntro,
          speaking: c.isSpeaking,
          onRepeat: c.repeatCaption,
          onSlower: c.repeatSlower,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.photo_library),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(StringsFil.gallery, maxLines: 1),
                ),
                onPressed: c.pickFromGallery,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                icon: Icon(
                  c.torchOn ? Icons.flashlight_off : Icons.flashlight_on,
                ),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${StringsFil.ilaw}: '
                    '${c.torchOn ? StringsFil.naka : StringsFil.hindiNaka}',
                    maxLines: 1,
                  ),
                ),
                onPressed: c.cameraReady ? c.toggleTorch : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Recognizing extends StatelessWidget {
  const _Recognizing();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 72,
          height: 72,
          child: CircularProgressIndicator(strokeWidth: 8),
        ),
        const SizedBox(height: 20),
        Text(
          StringsFil.reading,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ],
    ),
  );
}

class _Showing extends StatelessWidget {
  const _Showing({
    required this.c,
    required this.question,
    required this.onAskTyped,
  });

  final BasahinController c;
  final TextEditingController question;
  final VoidCallback onAskTyped;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final offer = c.dateOffer;
    final pendingSave = c.pendingSave;
    final smallButton = OutlinedButton.styleFrom(
      minimumSize: const Size(0, AlalayTheme.minButtonHeight),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    );
    // One row at every text size: labels shrink instead of wrapping.
    Widget control(
      IconData icon,
      String label,
      VoidCallback? onPressed, {
      ButtonStyle? style,
    }) => Expanded(
      child: OutlinedButton(
        style: style ?? smallButton,
        onPressed: onPressed,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [Icon(icon), const SizedBox(width: 4), Text(label)],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Read-aloud controls stay on screen while the text scrolls.
        Material(
          color: AlalayTheme.background,
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                control(
                  Icons.replay,
                  StringsFil.ulitin,
                  c.reading ? null : c.ulitin,
                ),
                const SizedBox(width: 6),
                control(
                  Icons.slow_motion_video,
                  StringsFil.masMabagal,
                  c.reading ? null : c.masMabagal,
                ),
                const SizedBox(width: 6),
                control(
                  Icons.stop,
                  StringsFil.tigil,
                  c.reading || c.isSpeaking ? c.tigil : null,
                  style: smallButton.copyWith(
                    foregroundColor: const WidgetStatePropertyAll(
                      AlalayTheme.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Questions that need "Oo" stay pinned in view while the text
        // scrolls with the reading.
        if (pendingSave != null)
          PinnedConfirm(
            question: ReplyTemplates.confirmSave(pendingSave),
            onYes: c.confirmSave,
            onNo: c.rejectSave,
          )
        else if (offer != null && !c.reading)
          PinnedConfirm(
            question: ReplyTemplates.dateOffer(offer),
            onYes: c.acceptDateOffer,
            onNo: c.declineDateOffer,
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AlalayTheme.gutter),
            children: [
              CaptionView(
                text: c.caption,
                speaking: c.isSpeaking && !c.reading,
                onRepeat: c.repeatCaption,
                onSlower: c.repeatSlower,
              ),
              const SizedBox(height: 12),
              HighlightedText(
                lines: c.lines,
                readingLine: c.readingLine,
                wordStart: c.wordStart,
                wordEnd: c.wordEnd,
              ),
              const SizedBox(height: 20),
              if (c.lastSaved != null)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AlalayTheme.danger,
                    side: const BorderSide(color: AlalayTheme.danger, width: 3),
                  ),
                  icon: const Icon(Icons.undo),
                  label: const Text(StringsFil.mali),
                  onPressed: c.undoSave,
                )
              else
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AlalayTheme.confirm,
                  ),
                  icon: const Icon(
                    Icons.bookmark_add,
                    color: AlalayTheme.onPrimary,
                  ),
                  label: const Text(StringsFil.iSaveIto),
                  onPressed: pendingSave == null ? c.saveDocument : null,
                ),
              const SizedBox(height: 20),
              Text(StringsFil.magtanong, style: text.titleLarge),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                icon: Icon(
                  c.listening ? Icons.hearing : Icons.mic,
                  color: AlalayTheme.onPrimary,
                ),
                label: Text(
                  c.listening ? StringsFil.nakikinig : StringsFil.speakQuestion,
                ),
                onPressed: c.listening ? null : c.askBySpeech,
              ),
              if (c.heard.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  ReplyTemplates.speechTestHeard(c.heard),
                  style: text.titleMedium,
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: question,
                style: text.bodyLarge,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onAskTyped(),
                decoration: const InputDecoration(
                  labelText: StringsFil.typeQuestion,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.send),
                label: const Text(StringsFil.ask),
                onPressed: onAskTyped,
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                icon: const Icon(Icons.photo_camera),
                label: const Text(StringsFil.scanAgain),
                onPressed: c.scanAgain,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
