import 'package:camera/camera.dart' show CameraPreview;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/basahin_controller.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/chat_bubbles.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/highlighted_text.dart';
import '../../widgets/page_header.dart';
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
    return switch (c.phase) {
      BasahinPhase.aiming => _Aiming(c: c),
      BasahinPhase.recognizing => const _Recognizing(),
      BasahinPhase.showing => _Showing(
        c: c,
        question: _question,
        onAskTyped: _askTyped,
      ),
    };
  }
}

/// Camera screen (Scan in the refs): dark, the preview inside yellow corner
/// brackets, the spoken hint as a caption, and a round yellow shutter.
class _Aiming extends StatelessWidget {
  const _Aiming({required this.c});

  final BasahinController c;

  @override
  Widget build(BuildContext context) {
    final camera = c.cameraController;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AlalayTheme.inkDark,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DarkTopBar(
              title: StringsFil.basahinTitle,
              trailing: HeaderDisc(
                icon: c.torchOn ? Icons.flash_off : Icons.flash_on,
                label:
                    '${StringsFil.ilaw}: '
                    '${c.torchOn ? StringsFil.naka : StringsFil.hindiNaka}',
                onTap: c.cameraReady ? c.toggleTorch : null,
              ),
            ),
            // The shutter stays at the bottom; the preview and caption
            // scroll above it, so nothing overflows at any text size.
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AlalayTheme.gutter,
                  ),
                  children: [
                    SizedBox(
                      height: box.maxHeight * 0.6,
                      child: _Brackets(
                        child: c.cameraReady && camera != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AlalayTheme.radiusCard,
                                ),
                                child: CameraPreview(camera),
                              )
                            : Center(
                                child: Text(
                                  c.cameraFailed
                                      ? StringsFil.noCamera
                                      : StringsFil.reading,
                                  textAlign: TextAlign.center,
                                  style: text.headlineSmall?.copyWith(
                                    color: AlalayTheme.onPrimary,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: AlalayTheme.space16),
                    CaptionView(
                      text: c.caption.isNotEmpty
                          ? c.caption
                          : ReplyTemplates.basahinIntro,
                      speaking: c.isSpeaking,
                      onRepeat: c.repeatCaption,
                      onSlower: c.repeatSlower,
                    ),
                    const SizedBox(height: AlalayTheme.space16),
                  ],
                ),
              ),
            ),
            _ShutterBar(c: c),
          ],
        ),
      ),
    );
  }
}

/// Flat dark top row: close disc, centred title, optional action disc.
class _DarkTopBar extends StatelessWidget {
  const _DarkTopBar({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    const slot = AlalayTheme.minButtonHeight;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AlalayTheme.space8),
      child: Row(
        children: [
          SizedBox(
            width: slot,
            height: slot,
            child: HeaderDisc(
              icon: Icons.close,
              label: StringsFil.isara,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: AlalayTheme.onPrimary),
            ),
          ),
          SizedBox(width: slot, height: slot, child: trailing),
        ],
      ),
    );
  }
}

/// Yellow corner brackets around the camera preview. Decorative.
class _Brackets extends StatelessWidget {
  const _Brackets({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: const _BracketPainter(),
      child: Padding(
        padding: const EdgeInsets.all(AlalayTheme.space12),
        child: child,
      ),
    );
  }
}

class _BracketPainter extends CustomPainter {
  const _BracketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const len = AlalayTheme.space24 + AlalayTheme.space8;
    const r = AlalayTheme.radiusSm;
    final paint = Paint()
      ..color = AlalayTheme.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = AlalayTheme.borderStrong
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    // One rounded L per corner.
    for (final (x, y, dx, dy) in [
      (0.0, 0.0, 1.0, 1.0),
      (w, 0.0, -1.0, 1.0),
      (0.0, h, 1.0, -1.0),
      (w, h, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y + dy * len)
          ..lineTo(x, y + dy * r)
          ..quadraticBezierTo(x, y, x + dx * r, y)
          ..lineTo(x + dx * len, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Bottom of the camera screen: gallery on the left, the shutter centred.
class _ShutterBar extends StatelessWidget {
  const _ShutterBar({required this.c});

  final BasahinController c;

  @override
  Widget build(BuildContext context) {
    final label = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: AlalayTheme.onPrimary);
    const shutter = AlalayTheme.iconDisc * 1.25;
    return Container(
      color: AlalayTheme.headerGradientEnd,
      padding: const EdgeInsets.symmetric(
        horizontal: AlalayTheme.gutter,
        vertical: AlalayTheme.space16,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: StringsFil.gallery,
              excludeSemantics: true,
              child: InkResponse(
                onTap: c.pickFromGallery,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const HeaderDisc(icon: Icons.photo_outlined),
                    Text(
                      StringsFil.gallery,
                      textAlign: TextAlign.center,
                      style: label,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            enabled: c.cameraReady,
            label: StringsFil.basahinCapture,
            excludeSemantics: true,
            child: InkResponse(
              key: const ValueKey('basahin-capture'),
              onTap: c.cameraReady ? c.capture : null,
              child: Container(
                width: shutter,
                height: shutter,
                padding: const EdgeInsets.all(AlalayTheme.space8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AlalayTheme.accent,
                    width: AlalayTheme.borderStrong,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.cameraReady
                        ? AlalayTheme.accent
                        : AlalayTheme.outline,
                  ),
                ),
              ),
            ),
          ),
          const Expanded(child: SizedBox.shrink()),
        ],
      ),
    );
  }
}

/// OCR in progress (Reading in the refs): dark, a yellow spinner and
/// "Binabasa..." in large white text.
class _Recognizing extends StatelessWidget {
  const _Recognizing();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AlalayTheme.inkDark,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AlalayTheme.gutterWide),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(
              width: AlalayTheme.iconDisc,
              height: AlalayTheme.iconDisc,
              child: CircularProgressIndicator(
                strokeWidth: AlalayTheme.borderStrong * 2,
              ),
            ),
            const SizedBox(height: AlalayTheme.space24),
            Semantics(
              liveRegion: true,
              child: Text(
                StringsFil.reading,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: AlalayTheme.onPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: AlalayTheme.space12),
            Row(
              children: [
                const Icon(
                  Icons.wifi_off,
                  size: 20,
                  color: AlalayTheme.onDarkMuted,
                ),
                const SizedBox(width: AlalayTheme.space8),
                Flexible(
                  child: Text(
                    StringsFil.phoneOnly,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: AlalayTheme.onDarkMuted),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// The text read aloud (BasahinRead in the refs): wavy header, the document
/// with the reading highlight, Ulitin / Mas mabagal / Tigil tiles, and
/// Magtanong / I-save ito pinned at the bottom.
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
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: StringsFil.basahinTitle,
            trailing: HeaderDisc(
              icon: Icons.photo_camera_outlined,
              label: StringsFil.scanAgain,
              onTap: c.scanAgain,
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
                Row(
                  children: [
                    const Icon(Icons.wifi_off, size: 20),
                    const SizedBox(width: AlalayTheme.space8),
                    Flexible(
                      child: Text(StringsFil.phoneOnly, style: text.labelSmall),
                    ),
                  ],
                ),
                const SizedBox(height: AlalayTheme.space12),
                HighlightedText(
                  lines: c.lines,
                  readingLine: c.readingLine,
                  wordStart: c.wordStart,
                  wordEnd: c.wordEnd,
                ),
                const SizedBox(height: AlalayTheme.space20),
                _ReadControls(c: c),
                const SizedBox(height: AlalayTheme.space16),
                CaptionView(
                  text: c.caption,
                  speaking: c.isSpeaking && !c.reading,
                  onRepeat: c.repeatCaption,
                  onSlower: c.repeatSlower,
                ),
                if (c.heard.isNotEmpty) ...[
                  const SizedBox(height: AlalayTheme.space16),
                  UserBubble(text: c.heard),
                ],
                const SizedBox(height: AlalayTheme.space20),
                Text(StringsFil.typeQuestion, style: text.titleSmall),
                const SizedBox(height: AlalayTheme.space8),
                TextField(
                  controller: question,
                  style: text.bodyLarge,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onAskTyped(),
                  decoration: InputDecoration(
                    hintText: StringsFil.typeQuestion,
                    suffixIcon: IconButton(
                      tooltip: StringsFil.ask,
                      icon: const Icon(Icons.send),
                      onPressed: onAskTyped,
                    ),
                  ),
                ),
                const SizedBox(height: AlalayTheme.space12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text(StringsFil.scanAgain),
                  onPressed: c.scanAgain,
                ),
              ],
            ),
          ),
          _ShowingFooter(c: c, pendingSave: pendingSave != null),
        ],
      ),
    );
  }
}

/// Ulitin, Mas mabagal and Tigil as three tiles; Tigil is yellow.
class _ReadControls extends StatelessWidget {
  const _ReadControls({required this.c});

  final BasahinController c;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ControlTile(
          icon: Icons.replay,
          label: StringsFil.ulitin,
          onPressed: c.reading ? null : c.ulitin,
        ),
        const SizedBox(width: AlalayTheme.space8),
        _ControlTile(
          icon: Icons.speed,
          label: StringsFil.masMabagal,
          onPressed: c.reading ? null : c.masMabagal,
        ),
        const SizedBox(width: AlalayTheme.space8),
        _ControlTile(
          icon: Icons.stop_circle_outlined,
          label: StringsFil.tigil,
          primary: true,
          onPressed: c.reading || c.isSpeaking ? c.tigil : null,
        ),
      ],
    );
  }
}

class _ControlTile extends StatelessWidget {
  const _ControlTile({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AlalayTheme.radiusCard),
    );
    final content = FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon), Text(label)],
      ),
    );
    const pad = EdgeInsets.symmetric(
      horizontal: AlalayTheme.space4,
      vertical: AlalayTheme.space8,
    );
    const size = Size(0, AlalayTheme.minButtonHeight * 1.2);
    return Expanded(
      child: primary
          ? ElevatedButton(
              style: ElevatedButton.styleFrom(
                shape: shape,
                padding: pad,
                minimumSize: size,
              ),
              onPressed: onPressed,
              child: content,
            )
          : OutlinedButton(
              style: OutlinedButton.styleFrom(
                shape: shape,
                padding: pad,
                minimumSize: size,
                side: const BorderSide(
                  color: AlalayTheme.outlineSoft,
                  width: AlalayTheme.borderThin,
                ),
              ),
              onPressed: onPressed,
              child: content,
            ),
    );
  }
}

/// "Magtanong" (yellow, mic) and "I-save ito" / "Mali" pinned at the bottom.
class _ShowingFooter extends StatelessWidget {
  const _ShowingFooter({required this.c, required this.pendingSave});

  final BasahinController c;
  final bool pendingSave;

  @override
  Widget build(BuildContext context) {
    Widget fit(String s) =>
        FittedBox(fit: BoxFit.scaleDown, child: Text(s, maxLines: 1));
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AlalayTheme.background,
        border: Border(top: BorderSide(color: AlalayTheme.card)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AlalayTheme.space16),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AlalayTheme.space12,
                    ),
                  ),
                  icon: Icon(c.listening ? Icons.hearing : Icons.mic_none),
                  label: fit(
                    c.listening ? StringsFil.nakikinig : StringsFil.magtanong,
                  ),
                  onPressed: c.listening ? null : c.askBySpeech,
                ),
              ),
              const SizedBox(width: AlalayTheme.space12),
              Expanded(
                child: c.lastSaved != null
                    ? OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AlalayTheme.space12,
                          ),
                        ),
                        icon: const Icon(Icons.undo),
                        label: fit(StringsFil.mali),
                        onPressed: c.undoSave,
                      )
                    : OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AlalayTheme.space12,
                          ),
                        ),
                        icon: const Icon(Icons.add),
                        label: fit(StringsFil.iSaveIto),
                        onPressed: pendingSave ? null : c.saveDocument,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
