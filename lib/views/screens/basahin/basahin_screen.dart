import 'package:camera/camera.dart' show CameraPreview;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/basahin_controller.dart';
import '../../../models/basahin_start.dart';
import '../../../models/detected_date.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/chat_bubbles.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/highlighted_text.dart';
import '../../widgets/list_card.dart';
import '../../widgets/page_header.dart';
import '../../widgets/status_bar_icons.dart';
import '../../widgets/urgent_alert_sheet.dart';
import '../../widgets/alalay_icons.dart';

/// Basahin: point the camera at printed text, capture, and hear it read
/// aloud with large highlighted captions. Works without internet.
class BasahinScreen extends StatefulWidget {
  const BasahinScreen({super.key, this.start = const BasahinStart.camera()});

  /// How it opens: the camera, for Lai's + button, or a document to show.
  final BasahinStart start;

  @override
  State<BasahinScreen> createState() => _BasahinScreenState();
}

class _BasahinScreenState extends State<BasahinScreen> {
  late final BasahinController _c = context.read<BasahinController>();
  final TextEditingController _question = TextEditingController();
  bool _sheetOpen = false;
  bool _closing = false;
  bool _dateSheetOpen = false;

  /// The offer whose sheet the senior already closed; it is not reopened by
  /// itself (the "May nakitang petsa" row opens it again).
  DetectedDate? _dismissedOffer;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _c.start(entry: widget.start);
    });
  }

  @override
  void dispose() {
    _c.removeListener(_onChange);
    _c.stop();
    _question.dispose();
    super.dispose();
  }

  /// Shows the call buttons as soon as urgent words are detected, and the
  /// date sheet once the reading is done.
  void _onChange() {
    if (!mounted) return;
    // For Lai: the photo was read; close and give the text to the chat.
    if (_c.handedOff && !_closing) {
      _closing = true;
      final doc = _c.takeHandoff();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop(doc);
      });
      return;
    }
    if (_c.urgent && !_sheetOpen) {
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
      return;
    }
    final offer = _c.dateOffer;
    if (offer != null &&
        offer != _dismissedOffer &&
        !_dateSheetOpen &&
        !_sheetOpen &&
        !_c.reading &&
        _c.pendingSave == null &&
        _c.phase == BasahinPhase.showing) {
      _openDateSheet(offer);
    }
  }

  Future<void> _openDateSheet(DetectedDate offer) async {
    _dateSheetOpen = true;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _DateSheet(offer: offer, c: _c),
    );
    _dateSheetOpen = false;
    // Still pending after closing: leave it to the row.
    if (_c.dateOffer == offer) _dismissedOffer = offer;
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
        onOpenOffer: (o) => _openDateSheet(o),
      ),
    };
  }
}

/// Camera screen (Scan in the refs): dark, the preview inside yellow corner
/// brackets, the spoken hint as a dark pill, and a round yellow shutter.
class _Aiming extends StatelessWidget {
  const _Aiming({required this.c});

  final BasahinController c;

  @override
  Widget build(BuildContext context) {
    final camera = c.cameraController;
    final text = Theme.of(context).textTheme;
    return StatusBarIcons.onDark(
      child: Scaffold(
        backgroundColor: context.colors.inkDark,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DarkTopBar(
                title: StringsFil.anoIto,
                trailing: HeaderDisc(
                  icon: c.torchOn ? AlalayGlyph.flash : AlalayGlyph.flash,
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
                      horizontal: AlalayTheme.gutterWide,
                    ),
                    children: [
                      SizedBox(
                        height: box.maxHeight * 0.65,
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
                        onDark: true,
                        compact: true,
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
      ),
    );
  }
}

/// Flat dark top row: white close disc, centred title, optional action disc.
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
              icon: AlalayGlyph.close,
              light: true,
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

/// Bottom of the camera screen: "Larawan" on the left, the shutter centred.
class _ShutterBar extends StatelessWidget {
  const _ShutterBar({required this.c});

  final BasahinController c;

  @override
  Widget build(BuildContext context) {
    final label = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: AlalayTheme.onPrimary);
    const shutter = AlalayTheme.iconDisc * 1.25;
    return Container(
      color: context.colors.headerGradientEnd,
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
                    const HeaderDisc(icon: AlalayGlyph.image),
                    Text(
                      StringsFil.larawan,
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
                        : context.colors.outline,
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

/// OCR in progress (Reading in the refs): dark, a yellow spinner,
/// "Binabasa po..." and the offline note.
class _Recognizing extends StatelessWidget {
  const _Recognizing();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return StatusBarIcons.onDark(
      child: Scaffold(
        backgroundColor: context.colors.inkDark,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _DarkTopBar(title: StringsFil.binabasa),
              Expanded(
                // Centred, and scrolls when large text makes it taller.
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AlalayTheme.gutterWide),
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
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
                              StringsFil.binabasaPo,
                              style: text.headlineSmall?.copyWith(
                                color: AlalayTheme.onPrimary,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                          const SizedBox(height: AlalayTheme.space4),
                          Text(
                            StringsFil.sandaliLang,
                            style: text.bodyMedium?.copyWith(
                              color: context.colors.onDarkSoft,
                            ),
                          ),
                          const SizedBox(height: AlalayTheme.space20),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AlalayTheme.space16,
                              vertical: AlalayTheme.space12,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.cardDark,
                              borderRadius: BorderRadius.circular(
                                AlalayTheme.radiusPill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AlalayIcon(
                                  AlalayGlyph.wifiOff,
                                  size: 18,
                                  color: context.colors.onDarkSoft,
                                ),
                                const SizedBox(width: AlalayTheme.space8),
                                Flexible(
                                  child: Text(
                                    StringsFil.offlinePill,
                                    style: text.labelSmall?.copyWith(
                                      color: context.colors.onDarkSoft,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The text read aloud (BasahinRead in the refs): wavy header with the
/// document name and scan time, A- / A+, the document with the reading
/// highlight, Ulitin / Mas mabagal / Tigil, the date row, and Magtanong /
/// I-save ito pinned at the bottom.
class _Showing extends StatelessWidget {
  const _Showing({
    required this.c,
    required this.question,
    required this.onAskTyped,
    required this.onOpenOffer,
  });

  final BasahinController c;
  final TextEditingController question;
  final VoidCallback onAskTyped;
  final ValueChanged<DetectedDate> onOpenOffer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final offer = c.dateOffer;
    final pendingSave = c.pendingSave;
    final at = c.capturedAt;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: c.documentTitle,
            caption: at == null ? null : StringsFil.scannedAt(at),
            trailing: HeaderDisc(
              icon: AlalayGlyph.camera,
              label: StringsFil.scanAgain,
              onTap: c.scanAgain,
            ),
          ),
          // A save question needs "Oo" and stays pinned in view while the
          // text scrolls with the reading.
          if (pendingSave != null)
            PinnedConfirm(
              question: ReplyTemplates.confirmSave(pendingSave),
              onYes: c.confirmSave,
              onNo: c.rejectSave,
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AlalayTheme.gutterWide),
              children: [
                if (c.isScamFlagged) ...[
                  _ScamWarningCard(
                    onDismiss: c.dismissScamWarning,
                    onProceed: c.proceedReadingFlagged,
                  ),
                  const SizedBox(height: AlalayTheme.space16),
                ],
                Row(
                  children: [
                    const AlalayIcon(AlalayGlyph.wifiOff, size: 16),
                    const SizedBox(width: AlalayTheme.space8),
                    Expanded(
                      child: Text(
                        StringsFil.phoneOnly,
                        style: text.labelSmall?.copyWith(
                          color: context.colors.inkMuted,
                        ),
                      ),
                    ),
                    _SizeButton(
                      label: 'A−',
                      semantic: StringsFil.textSmaller,
                      onTap: c.smallerText,
                    ),
                    const SizedBox(width: AlalayTheme.space8),
                    _SizeButton(
                      label: 'A+',
                      semantic: StringsFil.textBigger,
                      onTap: c.biggerText,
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
                const SizedBox(height: AlalayTheme.space16),
                if (c.reading)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AlalayTheme.space12),
                    child: Row(
                      children: [
                        const AlalayIcon(AlalayGlyph.lai, size: 18),
                        const SizedBox(width: AlalayTheme.space8),
                        Text(
                          StringsFil.speakingAloud,
                          style: text.labelSmall?.copyWith(
                            color: context.colors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                _ReadControls(c: c),
                const SizedBox(height: AlalayTheme.space16),
                if (offer != null && !c.reading)
                  ListCard(
                    icon: AlalayGlyph.calendar,
                    title: StringsFil.dateFoundRow,
                    headline:
                        '${ReplyTemplates.monthDay(offer.date)} – '
                        '${ReplyTemplates.dateLabel(offer.label)}',
                    trailing: AlalayIcon(
                      AlalayGlyph.chevronRight,
                      color: context.colors.inkSubtle,
                    ),
                    onTap: () => onOpenOffer(offer),
                  ),
                if (c.hasExtractedInfo && !c.reading) ...[
                  const SizedBox(height: AlalayTheme.space16),
                  _ExtractedInfoSection(c: c, onOpenOffer: onOpenOffer),
                ],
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
                      icon: const AlalayIcon(AlalayGlyph.send),
                      onPressed: onAskTyped,
                    ),
                  ),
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

/// Round "A-" / "A+" button next to the document (BasahinRead).
class _ExtractedInfoSection extends StatelessWidget {
  const _ExtractedInfoSection({required this.c, required this.onOpenOffer});

  final BasahinController c;
  final ValueChanged<DetectedDate> onOpenOffer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (c.extractedDates.isNotEmpty) ...[
          Text(StringsFil.infoDatesTitle, style: text.titleSmall),
          const SizedBox(height: AlalayTheme.space8),
          for (final d in c.extractedDates) ...[
            ListCard(
              icon: AlalayGlyph.calendar,
              title: ReplyTemplates.dateLabel(d.label),
              headline: d.sourceLine,
              trailing: Text(
                d.offersReminder(now)
                    ? StringsFil.infoRemindAction
                    : StringsFil.infoSaveAction,
                style: text.labelLarge,
              ),
              onTap: () => d.offersReminder(now)
                  ? onOpenOffer(d)
                  : c.saveExtractedItem(
                      item:
                          '${c.documentTitle}: ${ReplyTemplates.dateLabel(d.label)}',
                      content: d.sourceLine,
                      eventDate: d.date,
                    ),
            ),
            const SizedBox(height: AlalayTheme.space8),
          ],
        ],
        if (c.candidatePhoneNumbers.isNotEmpty) ...[
          Text(StringsFil.infoPhonesTitle, style: text.titleSmall),
          const SizedBox(height: AlalayTheme.space8),
          for (final p in c.candidatePhoneNumbers) ...[
            ListCard(
              icon: AlalayGlyph.phone,
              title: p.label ?? StringsFil.infoPhonesTitle,
              headline: p.raw,
              trailing: Text(StringsFil.infoSaveAction, style: text.labelLarge),
              onTap: () => c.saveExtractedItem(
                item:
                    '${c.documentTitle}: ${p.label ?? StringsFil.infoPhonesTitle}',
                content: p.sourceLine,
              ),
            ),
            const SizedBox(height: AlalayTheme.space8),
          ],
        ],
        if (c.candidateAmounts.isNotEmpty) ...[
          Text(StringsFil.infoAmountsTitle, style: text.titleSmall),
          const SizedBox(height: AlalayTheme.space8),
          for (final a in c.candidateAmounts) ...[
            ListCard(
              icon: AlalayGlyph.document,
              title: StringsFil.infoAmountsTitle,
              headline: a.line,
              trailing: Text(StringsFil.infoSaveAction, style: text.labelLarge),
              onTap: () => c.saveExtractedItem(
                item: '${c.documentTitle}: ${StringsFil.infoAmountsTitle}',
                content: a.line,
              ),
            ),
            const SizedBox(height: AlalayTheme.space8),
          ],
        ],
        if (c.candidateLocations.isNotEmpty) ...[
          Text(StringsFil.infoLocationsTitle, style: text.titleSmall),
          const SizedBox(height: AlalayTheme.space8),
          for (final loc in c.candidateLocations) ...[
            ListCard(
              icon: AlalayGlyph.pin,
              title: loc.label ?? StringsFil.infoLocationsTitle,
              headline: loc.text,
              trailing: Text(StringsFil.infoSaveAction, style: text.labelLarge),
              onTap: () => c.saveExtractedItem(
                item:
                    '${c.documentTitle}: ${loc.label ?? StringsFil.infoLocationsTitle}',
                content: loc.sourceLine,
              ),
            ),
            const SizedBox(height: AlalayTheme.space8),
          ],
        ],
      ],
    );
  }
}

class _ScamWarningCard extends StatelessWidget {
  const _ScamWarningCard({required this.onDismiss, required this.onProceed});

  final VoidCallback onDismiss;
  final VoidCallback onProceed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.colors;
    return Semantics(
      container: true,
      label: '${StringsFil.scamWarningTitle}. ${StringsFil.scamWarningBody}',
      child: Container(
        padding: const EdgeInsets.all(AlalayTheme.space16),
        decoration: BoxDecoration(
          color: colors.danger.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AlalayTheme.radiusCard),
          border: Border.all(color: colors.danger, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              StringsFil.scamWarningTitle,
              style: text.titleLarge?.copyWith(
                color: colors.danger,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AlalayTheme.space8),
            Text(StringsFil.scamWarningBody, style: text.bodyLarge),
            const SizedBox(height: AlalayTheme.space16),
            SizedBox(
              height: AlalayTheme.minButtonHeight,
              child: FilledButton(
                onPressed: onDismiss,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.danger,
                  foregroundColor: colors.surface,
                ),
                child: Text(StringsFil.scamDismiss),
              ),
            ),
            const SizedBox(height: AlalayTheme.space8),
            SizedBox(
              height: AlalayTheme.minButtonHeight,
              child: OutlinedButton(
                onPressed: onProceed,
                child: Text(StringsFil.scamProceed),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SizeButton extends StatelessWidget {
  const _SizeButton({
    required this.label,
    required this.semantic,
    required this.onTap,
  });

  final String label;
  final String semantic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantic,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: context.colors.outlineSoft),
          ),
          child: Text(label, style: Theme.of(context).textTheme.labelLarge),
        ),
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
          icon: AlalayGlyph.refresh,
          label: StringsFil.ulitin,
          onPressed: c.reading ? null : c.ulitin,
        ),
        const SizedBox(width: AlalayTheme.space8),
        _ControlTile(
          icon: AlalayGlyph.gauge,
          label: StringsFil.masMabagal,
          onPressed: c.reading ? null : c.masMabagal,
        ),
        const SizedBox(width: AlalayTheme.space8),
        _ControlTile(
          icon: AlalayGlyph.stop,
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

  final AlalayGlyph icon;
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
        children: [AlalayIcon(icon), Text(label)],
      ),
    );
    const pad = EdgeInsets.symmetric(
      horizontal: AlalayTheme.space4,
      vertical: AlalayTheme.space8,
    );
    const size = Size(0, AlalayTheme.minButtonHeight);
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
    const pad = EdgeInsets.symmetric(horizontal: AlalayTheme.space12);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.background,
        border: Border(top: BorderSide(color: context.colors.card)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AlalayTheme.space16),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(padding: pad),
                  icon: AlalayIcon(
                    c.listening ? AlalayGlyph.volume : AlalayGlyph.mic,
                  ),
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
                        style: OutlinedButton.styleFrom(padding: pad),
                        icon: const AlalayIcon(AlalayGlyph.undo),
                        label: fit(StringsFil.mali),
                        onPressed: c.undoSave,
                      )
                    : OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(padding: pad),
                        icon: const AlalayIcon(AlalayGlyph.plus),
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

/// The reminder offer as a bottom sheet (DateFound-Light.png): the date, what
/// it is, the question, and "Oo, paalalahanan ako" / "Huwag na po". Nothing
/// is created until "Oo".
class _DateSheet extends StatelessWidget {
  const _DateSheet({required this.offer, required this.c});

  final DetectedDate offer;
  final BasahinController c;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final date = offer.date;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AlalayTheme.gutterWide,
          0,
          AlalayTheme.gutterWide,
          AlalayTheme.space16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: AlalayTheme.discSm,
                  height: AlalayTheme.discSm,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AlalayTheme.accent,
                    shape: BoxShape.circle,
                  ),
                  child: const AlalayIcon(
                    AlalayGlyph.calendar,
                    color: AlalayTheme.onAccent,
                  ),
                ),
                const SizedBox(width: AlalayTheme.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        StringsFil.dateFoundLabel,
                        style: text.bodySmall?.copyWith(
                          color: context.colors.inkMuted,
                        ),
                      ),
                      Text(
                        '${ReplyTemplates.monthDay(date)}, ${date.year}',
                        style: text.titleLarge,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AlalayTheme.space12),
            Text(ReplyTemplates.dateLabel(offer.label), style: text.bodyLarge),
            const SizedBox(height: AlalayTheme.space16),
            Text(StringsFil.dateAsk, style: text.titleLarge),
            const SizedBox(height: AlalayTheme.space4),
            Text(
              StringsFil.dateExplain,
              style: text.bodySmall?.copyWith(color: context.colors.inkMuted),
            ),
            const SizedBox(height: AlalayTheme.space20),
            ElevatedButton.icon(
              icon: const AlalayIcon(AlalayGlyph.bell),
              label: const Text(StringsFil.dateYes),
              onPressed: () {
                Navigator.of(context).pop();
                c.acceptDateOffer();
              },
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                c.declineDateOffer();
              },
              child: const Text(
                StringsFil.dateNo,
                style: TextStyle(decoration: TextDecoration.underline),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
