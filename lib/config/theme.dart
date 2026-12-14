import 'package:flutter/material.dart';

/// Large-text, high-contrast theme for older eyes, in a light and a dark
/// version copied from `assets/design-reference/{Light,Dark}`.
///
/// * Text sizes are the design sizes at 1.0x; the user's text size from
///   Setup scales them through the app-wide `textScaler`.
/// * Every button is at least 64 dp tall (Material's minimum is 48 dp).
/// * Colours always come with text or icons; colour alone never carries
///   meaning.
///
/// Colours that change with the theme live in [AlalayColors]; read them
/// with `context.colors`. Everything here is the same in both themes.
abstract final class AlalayTheme {
  static const String _font = 'Poppins';
  static const double minButtonHeight = 64;
  static const double gutter = 20;

  /// Widest the app's content gets. On an iPad (or Android tablet) the
  /// phone layouts sit in a centred column this wide instead of stretching.
  static const double maxContentWidth = 600;

  // Brand sheet colours: only for the logo, launcher icon and splash.
  static const Color brandInk = Color(0xFF111111);
  static const Color brandGold = Color(0xFFF5B300);
  static const Color brandPaper = Color(0xFFFFFFFF);

  /// Yellow for the main action and the active state, in both themes.
  /// Text on it is [onAccent].
  static const Color accent = Color(0xFFFFCE3F);

  /// Text and icons on [accent] and other light fills, in both themes.
  static const Color onAccent = Color(0xFF1F1914);

  /// Ink disc on a yellow card, in both themes.
  static const Color discOnAccent = Color(0xFF1A1612);

  /// Text and icons on the dark header and dark alert screens.
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color highlight = Color(0xFFFFE066);

  /// Behind the line being read; ink on it stays above 7:1.
  static const Color highlightPale = Color(0xFFFFF6CC);
  static const Color statusGreen = Color(0xFF3FAF55);

  /// Round icon disc inside big action buttons and cards.
  static const double iconDisc = 64;

  /// Text and icons on [color]: [onAccent] on light fills, white on dark ones.
  static Color onColor(Color color) =>
      color.computeLuminance() > 0.5 ? onAccent : onPrimary;

  // Scale tokens: use these instead of literals in views.
  static const double radiusSm = 12;
  static const double radiusCard = 16;
  static const double radiusSheet = 24;
  static const double radiusPill = 28;
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double borderThin = 1.5;
  static const double borderStrong = 3;
  static const double elevationRaised = 2;

  /// Dims the screen behind a centered question ([ConfirmOverlay]).
  static const Color scrim = Color(0xB3000000);

  /// Outlined button for destructive actions ("Burahin", "Hindi").
  static ButtonStyle dangerOutlined(BuildContext context) {
    final danger = context.colors.danger;
    return OutlinedButton.styleFrom(
      foregroundColor: danger,
      side: BorderSide(color: danger, width: borderStrong),
    );
  }

  /// Height of the five-tab bar.
  static const double tabBarHeight = 84;

  // Home design (Home-Light.svg, 1 svg unit = 1.331 dp).
  static const double headerHeight = 234;

  /// Deepest dip of the header's bottom wave (all refs share one curve).
  static const double headerCurve = 32;

  /// Space under the last header line, wave included.
  static const double headerBottom = 50;

  /// Home's header is taller under its headline (Home-Light: 234 dp).
  static const double homeHeaderBottom = 58;

  /// Space under a header that has only its top row (Lai).
  static const double headerBottomRow = 44;

  /// Page space between the header's wave and the first content. Like the
  /// space above the wave, it grows with the text size.
  static const double underWave = space8;

  /// Centred small title ("Settings") and the glyph inside header discs.
  static const double headerTitle = 18.5;
  static const double headerGlyph = 20;

  /// Yellow icon disc left of a tab root's heading, and its glyph.
  /// Same size as the speaker disc, so the top row reads as one line.
  static const double headerIdentity = 48;
  static const double headerIdentityGlyph = 24;

  /// Header discs and icons stop growing with text at this factor.
  static const double headerScaleMax = 1.3;

  /// Home: the brand mark (40 dp tall) and the greeting line.
  static const double homeLogo = 40;
  static const double greeting = 16;

  /// Setup's first header: the wordmark size, and the tagline width as a
  /// share of the wordmark width (a little wider, so the two read as a block).
  static const double welcomeLogo = 88;
  static const double welcomeTaglineSpan = 1.1;

  /// Extra room above and below Setup's first header content.
  static const double welcomeHeaderPad = 32;

  /// Space above every header's top row of discs (logo, back, speaker),
  /// so the row sits at the same height on every screen.
  static const double headerTop = 24;

  /// Lai's reply text is larger than the user's (LaiAsk: 19 vs 17).
  static const double laiBubbleText = 19;

  /// Oo / Hindi under a Lai bubble: 56 dp tall, indented to the bubble.
  static const double answerHeight = 56;
  static const double answerIndent = 50;

  /// Glyph in Lai's 48 dp header avatar.
  static const double laiAvatarGlyph = 26;
  static const double micGlyph = 24;
  static const double gutterWide = 24;

  /// Home cards: gap between the two action cards, their radius, and the
  /// small icon disc of list cards (Home-Light.png).
  static const double cardGap = 10;
  static const double radiusCardLg = 24;
  static const double discSm = 48;
  static const double discMd = 52;

  /// Glyph in a list card's 48 dp disc, and the card's subtitle size.
  static const double listGlyph = 22;
  static const double listSub = 14;

  /// Yellow edge of the Home "Ihanda ang AlalAi" setup card.
  static const double taskCardEdge = 2;

  /// Mga Gamit rows (Features-Light): 72 dp disc, 34 dp glyph.
  static const double featureDisc = 72;
  static const double featureGlyph = 34;
  static const double featurePad = 18;
  static const double featureExtra = 13.5;

  /// Trailing chevron in cards and rows.
  static const double chevron = 22;
  static const double chevronSm = 18;
  static const double avatar = 40;
  static const double avatarLg = 76;
  static const double rowHeight = 64;
  static const double rowDisc = 44;
  static const double listenMic = 72;
  static const double homeCardHeight = 168;

  /// Lai's floating message: room kept under it on opened screens (one
  /// pinned button row), its tallest share of the screen, the corner icon,
  /// and how far or fast a drag must go to close it or open the chat.
  static const double bubbleBottomClear = minButtonHeight + space24;
  static const double bubbleMaxHeight = 0.4;
  static const double bubbleGlyph = 20;
  static const double bubbleDragDistance = 56;
  static const double bubbleDragVelocity = 400;

  /// Pulling the Lai button up: share of the way after which letting go
  /// opens the chat page (otherwise it slides back).
  static const double pullOpenAt = 0.35;

  /// The faint yellow edge Lai's floating message keeps after speaking.
  static const double floatEdgeAlpha = 0.45;

  /// The bobbing up-arrow over the Lai button: size and how far it bobs.
  static const double pullHintGlyph = 26;
  static const double pullHintDisc = 40;
  static const double pullHintStroke = 3;
  static const double pullHintBob = 8;

  /// The soft shadow the chat page and the Lai button cast while pulled.
  static const double pullShadowBlur = 18;
  static const double pullShadowLift = 4;

  /// The Lai button lifted off the bar while dragged: a wide soft shadow
  /// and a tight one under it, so it reads as raised over any tab.
  static const double fabLiftBlur = 30;
  static const double fabLiftDrop = 12;
  static const double fabLiftSpread = 2;
  static const double fabLiftAlpha = 0.55;
  static const double fabLiftTightBlur = 8;
  static const double fabLiftTightDrop = 4;
  static const double fabLiftTightAlpha = 0.35;

  /// How dark the tab behind gets (share of black) when the chat page is
  /// pulled all the way up; it darkens gradually with the pull.
  static const double pullDim = 0.5;

  /// Lai's history panel (from ☰): share of the screen width, its widest,
  /// and the rounded highlight of a row.
  static const double historyPanelShare = 0.86;
  static const double historyPanelMax = 380;
  static const double radiusRow = 14;

  /// The history panel's ⋯ menu: its narrowest, and the "+" disc beside
  /// "Bagong usapan".
  static const double menuMinWidth = 232;
  static const double panelActionDisc = 32;
  static const double panelActionGlyph = 20;

  /// The history icon beside "Mga usapan" on the dark header band (dark in
  /// both themes): larger than a disc glyph, in a quiet mid gray.
  static const double historyGlyph = 40;
  static const Color historyIcon = Color(0xFF8E9196);

  /// The Lai chat input box and the stroke of the dots in a "more" icon.
  static const double radiusInput = 24;

  /// Lai's chat input, slim like a messaging app: the box height (also
  /// the + and send tap squares), and the send icon's bolder line.
  static const double inputBoxHeight = 52;
  static const double inputGlyph = 24;
  static const double sendStroke = 2.2;
  static const double cursorWidth = 2;
  static const double moreStroke = 3;

  /// The send icon while it cannot send (empty box, Lai answering).
  static const double sendDimAlpha = 0.35;

  /// The listening card: width share and tallest share of the screen.
  static const double listeningWidth = 0.84;
  static const double listeningMaxHeight = 0.7;

  /// The checkbox on a Setup permission row, and its spinner stroke.
  static const double checkBox = 30;
  static const double radiusCheck = 8;
  static const double spinnerStroke = 3;
  static const double homeCardPadding = 18;

  /// Padding of a full-width Home action card (large text): a row needs
  /// less height than the half-width tile, so both actions stay above the
  /// fold (HO-01).
  static const EdgeInsets homeCardWidePadding = EdgeInsets.symmetric(
    horizontal: homeCardPadding,
    vertical: space12,
  );
  static const double homeCardGlyph = 32;

  /// Visual height of small inline pills; the tap area stays 48.
  static const double pillHeight = 44;

  /// Inside a text field: room around the typed text without making the
  /// field look heavier than the 17 px body text it holds.
  static const EdgeInsets fieldPadding = EdgeInsets.symmetric(
    horizontal: space16,
    vertical: space16,
  );

  /// Gap between a field's label (above) and the field.
  static const double fieldLabelGap = space8;

  /// Gap between two labelled fields in a form.
  static const double fieldGap = space20;

  /// [PillSegments] keeps a row while each label fits at this share of its
  /// size or more; below that the choices stack, so no word is ever cut.
  static const double pillMinShrink = 0.85;

  /// Padding inside one pill choice: side room so the yellow pill does not
  /// hug its word, and vertical room when the choices stack.
  static const EdgeInsets pillPadding = EdgeInsets.symmetric(
    horizontal: space12,
    vertical: space8,
  );

  /// Round header buttons and the Lai avatar (48 in the refs).
  static const double headerBar = 48;
  static const double radiusAction = 28;
  static const double radiusListCard = 22;
  static const double radiusTabBar = 26;

  /// Raised Lai button: 72 dp with a 5 dp ring, centred 10 dp below the
  /// bar's top edge (TabBar-Light), so it stays inside the bar's strip.
  static const double laiFab = 72;
  static const double laiRing = 5;
  static const double laiFabDrop = 10;
  static const double laiFabGlyph = 30;
  static const double laiRaise = 28;
  static const double tabIcon = 26;
  static const double tabIconTop = 14;
  static const double tabLaiLabel = 14.5;
  static const double tabLaiLabelTop = 48;
  static const double shadowBlur = 12;

  // Motion tokens. Kept short and calm; every animation also collapses to
  // zero length when the device asks for reduced motion (see Motion).
  static const Duration motionFast = Duration(milliseconds: 120);
  static const Duration motionBase = Duration(milliseconds: 220);
  static const Duration motionSlow = Duration(milliseconds: 320);
  static const Curve motionCurve = Curves.easeOutCubic;
  static const double pressScale = 0.97;
  static const double enterOffset = 12;

  // Senior-friendly wheel time picker tokens (SU-04, SU-05, SE-01, NF-06).
  static const double timePickerItemExtent = minButtonHeight;
  static const int timePickerVisibleRows = 5;
  static const double timePickerSelectedText = 34;
  static const double timePickerUnselectedText = 24;
  static const double timePickerPeriodText = 28;
  static const double timePickerPeriodUnselectedText = 21;
  static const double timePickerRadius = radiusListCard;
  static const double timePickerDiameterRatio = 2.4;
  static const double timePickerSqueeze = 0.96;
  static const double timePickerFadeNear = 0.58;
  static const double timePickerFadeMid = 0.28;
  static const double timePickerFadeFar = 0.14;

  static ThemeData light() => _build(AlalayColors.light, Brightness.light);

  /// Built once, for content drawn on yellow in the dark theme
  /// (see `LightSurface`).
  static final ThemeData lightCached = light();
  static ThemeData dark() => _build(AlalayColors.dark, Brightness.dark);

  static ThemeData _build(AlalayColors c, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.inkDark,
      onPrimary: onPrimary,
      secondary: c.confirm,
      onSecondary: isDark ? onAccent : onPrimary,
      error: c.danger,
      onError: isDark ? onAccent : onPrimary,
      surface: c.background,
      onSurface: c.ink,
      outline: c.outline,
    );

    // Sizes measured from the design SVGs (glyph heights x 1.331).
    final textTheme = const TextTheme(
      // Big time on the reminder alert.
      displayMedium: TextStyle(fontSize: 43, fontWeight: FontWeight.w500),
      // Page heading on the dark header ("Mga Gamit").
      displaySmall: TextStyle(fontSize: 30, fontWeight: FontWeight.w400),
      headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w500),
      // Card titles ("Basahin", "Ano ito?").
      headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
      // Lai's name, option titles, the Setup question.
      titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
      // List-card headlines and Settings section labels.
      titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
      // Row titles (Profile, Settings).
      titleSmall: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w500),
      bodyLarge: TextStyle(fontSize: 17, height: 1.4),
      bodyMedium: TextStyle(fontSize: 15, height: 1.4),
      bodySmall: TextStyle(fontSize: 13, height: 1.4),
      // Pill buttons ("Oo", "Simulan po natin", the mic bar).
      labelLarge: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w500),
      labelMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      labelSmall: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
    ).apply(fontFamily: _font, bodyColor: c.ink, displayColor: c.ink);

    // Every button in the design references is a pill.
    const buttonShape = StadiumBorder();
    const buttonSize = Size(double.infinity, minButtonHeight);
    const buttonIcon = 26.0;
    const buttonPadding = EdgeInsets.symmetric(horizontal: 24, vertical: 16);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: _font,
      colorScheme: scheme,
      extensions: [c],
      scaffoldBackgroundColor: c.background,
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: c.inkDark,
        foregroundColor: onPrimary,
        centerTitle: true,
        toolbarHeight: 68,
        scrolledUnderElevation: 0,
        titleTextStyle: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: onPrimary,
        ),
        iconTheme: const IconThemeData(size: 32, color: onPrimary),
      ),
      iconTheme: IconThemeData(size: 32, color: c.ink),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          disabledBackgroundColor: c.card,
          elevation: 0,
          minimumSize: buttonSize,
          iconSize: buttonIcon,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          minimumSize: buttonSize,
          iconSize: buttonIcon,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      // Light: white pill on cream. Dark: see-through pill with a grey edge.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          backgroundColor: isDark ? Colors.transparent : c.surface,
          minimumSize: buttonSize,
          iconSize: buttonIcon,
          padding: buttonPadding,
          shape: buttonShape,
          side: BorderSide(color: c.outlineSoft, width: 1),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(minButtonHeight, minButtonHeight),
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(minButtonHeight, minButtonHeight),
          iconSize: 32,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusListCard),
        ),
      ),
      // On: yellow track, dark thumb; off: pale track. The state is also
      // written out beside each switch, so it never rests on colour.
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(discOnAccent),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? accent : c.outlineSoft,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, minButtonHeight)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? accent : c.card,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? onAccent : c.ink,
          ),
          side: WidgetStateProperty.resolveWith(
            (s) => BorderSide(
              color: s.contains(WidgetState.selected) ? c.selectedEdge : c.card,
              width: borderThin,
            ),
          ),
          textStyle: WidgetStatePropertyAll(textTheme.labelMedium),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? c.card : c.surface,
        selectedColor: accent,
        checkmarkColor: onAccent,
        labelStyle: textTheme.labelMedium,
        shape: const StadiumBorder(),
        side: BorderSide(color: c.outlineSoft, width: borderThin),
        padding: const EdgeInsets.symmetric(
          horizontal: space12,
          vertical: space8,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          borderSide: BorderSide.none,
        ),
        // The focus ring is the only border, so it is thick and high-contrast.
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          borderSide: BorderSide(color: c.ink, width: borderThin * 2),
        ),
        contentPadding: fieldPadding,
        // Field text follows the body scale (bodyLarge), like every other
        // line in the app; labels sit above the field (LabeledField).
        // Explicit colours: the Material defaults went dark-on-dark once the
        // label floated (focused or filled), so the senior lost the label.
        labelStyle: textTheme.bodyLarge?.copyWith(color: c.inkMuted),
        floatingLabelStyle: textTheme.bodyMedium?.copyWith(color: c.ink),
        hintStyle: textTheme.bodyLarge?.copyWith(color: c.inkSubtle),
        helperStyle: textTheme.bodySmall?.copyWith(color: c.inkMuted),
        errorStyle: textTheme.bodySmall?.copyWith(color: c.danger),
        helperMaxLines: 3,
        errorMaxLines: 3,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSheet),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: c.outlineSoft,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusSheet),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.divider, thickness: 1.5),
      expansionTileTheme: const ExpansionTileThemeData(
        shape: Border(),
        collapsedShape: Border(),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        circularTrackColor: c.card,
        linearTrackColor: c.card,
        linearMinHeight: 8,
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        activeTrackColor: accent,
        inactiveTrackColor: c.card,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.2),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        contentTextStyle: const TextStyle(fontSize: 22, color: onPrimary),
        backgroundColor: c.inkDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
        ),
      ),
    );
  }
}

/// Colours that change between the light and dark theme. Values are taken
/// from the design SVGs: each light colour is paired with the dark colour
/// drawn at the same spot in the matching Dark screen.
@immutable
class AlalayColors extends ThemeExtension<AlalayColors> {
  const AlalayColors({
    required this.ink,
    required this.inkMuted,
    required this.inkSubtle,
    required this.inkDark,
    required this.background,
    required this.surface,
    required this.card,
    required this.tabBar,
    required this.outlineSoft,
    required this.outline,
    required this.divider,
    required this.selectedEdge,
    required this.headerGradientStart,
    required this.headerGradientEnd,
    required this.headerEdge,
    required this.onDarkMuted,
    required this.onDarkSoft,
    required this.cardDark,
    required this.accentSoft,
    required this.onAccentSoft,
    required this.discOnAccentSoft,
    required this.iconOnAccentSoftDisc,
    required this.confirm,
    required this.danger,
    required this.warningCard,
    required this.warningInk,
    required this.successSoft,
    required this.dangerSoft,
    required this.guardInk,
    required this.shadow,
    required this.pickerHighlight,
  });

  /// Main text. Contrast against [background] and [card] is above 7:1.
  final Color ink;
  final Color inkMuted;
  final Color inkSubtle;

  /// Full-screen dark surfaces: reminder alerts, the camera, urgent sheet.
  final Color inkDark;
  final Color background;

  /// Raised round discs and white pills on cards.
  final Color surface;

  /// Soft fill behind list cards and segments.
  final Color card;
  final Color tabBar;

  /// Hairline border on cards; never the only sign of state.
  final Color outlineSoft;
  final Color outline;
  final Color divider;

  /// Border around the selected segment (none in dark).
  final Color selectedEdge;
  final Color headerGradientStart;
  final Color headerGradientEnd;

  /// Line along the header's wave (dark only).
  final Color headerEdge;

  /// Secondary text on the dark header.
  final Color onDarkMuted;

  /// Secondary text on full-screen dark surfaces.
  final Color onDarkSoft;

  /// Raised surface on dark screens (hint pill, offline pill).
  final Color cardDark;

  /// Second-rank yellow surfaces: the user's chat bubble, the mic bar and
  /// the "Magsalita" card. Yellow in light, grey in dark.
  final Color accentSoft;
  final Color onAccentSoft;
  final Color discOnAccentSoft;
  final Color iconOnAccentSoftDisc;

  final Color confirm;
  final Color danger;
  final Color warningCard;
  final Color warningInk;
  final Color successSoft;
  final Color dangerSoft;
  final Color guardInk;
  final Color shadow;

  /// Rounded highlight band behind the selected row in `AlalayTimePicker`.
  final Color pickerHighlight;

  static const light = AlalayColors(
    ink: Color(0xFF1F1914),
    inkMuted: Color(0xFF3C3632),
    inkSubtle: Color(0xFF46403B),
    inkDark: Color(0xFF1A1612),
    background: Color(0xFFFFFBF6),
    surface: Color(0xFFFFFFFF),
    card: Color(0xFFF5EEE5),
    tabBar: Color(0xFFFFFFFF),
    outlineSoft: Color(0xFFD5CCC1),
    outline: Color(0xFF3A3A3A),
    divider: Color(0xFFE9E1D7),
    selectedEdge: Color(0xFF1F1914),
    headerGradientStart: Color(0xFF484848),
    headerGradientEnd: Color(0xFF151515),
    headerEdge: Color(0x00000000),
    onDarkMuted: Color(0xFFBEBEBE),
    onDarkSoft: Color(0xFFD2C7BA),
    cardDark: Color(0xFF2B241E),
    accentSoft: AlalayTheme.accent,
    onAccentSoft: AlalayTheme.onAccent,
    discOnAccentSoft: AlalayTheme.discOnAccent,
    iconOnAccentSoftDisc: AlalayTheme.accent,
    confirm: Color(0xFF1E6626),
    danger: Color(0xFFA51D1D),
    warningCard: Color(0xFFFBEFD9),
    warningInk: Color(0xFF734A00),
    successSoft: Color(0xFFE6F2E6),
    dangerSoft: Color(0xFFFBE7E5),
    guardInk: Color(0xFF2F2A25),
    shadow: Color(0x143C2814),
    pickerHighlight: Color(0xFFEFEEEB),
  );

  static const dark = AlalayColors(
    ink: Color(0xFFE4E6EB),
    inkMuted: Color(0xFFC4C7CC),
    inkSubtle: Color(0xFFBDC0C5),
    inkDark: Color(0xFF0F1011),
    background: Color(0xFF18191A),
    surface: Color(0xFF3A3B3C),
    card: Color(0xFF242526),
    tabBar: Color(0xFF1E1F20),
    outlineSoft: Color(0xFF3E4042),
    outline: Color(0xFFBDC0C5),
    divider: Color(0xFF2F3031),
    selectedEdge: Color(0x00000000),
    headerGradientStart: Color(0xFF242526),
    headerGradientEnd: Color(0xFF242526),
    headerEdge: Color(0xFF4E5052),
    onDarkMuted: Color(0xFFC4C7CC),
    onDarkSoft: Color(0xFFC4C7CC),
    cardDark: Color(0xFF242526),
    accentSoft: Color(0xFF3A3B3C),
    onAccentSoft: Color(0xFFE4E6EB),
    discOnAccentSoft: AlalayTheme.accent,
    iconOnAccentSoftDisc: AlalayTheme.onAccent,
    confirm: Color(0xFF7BD88A),
    danger: Color(0xFFFF8A80),
    warningCard: Color(0xFF3A2E14),
    warningInk: Color(0xFFF2B84B),
    successSoft: Color(0xFF17301D),
    dangerSoft: Color(0xFF3A1D1B),
    guardInk: Color(0xFFD8DADF),
    shadow: Color(0x40000000),
    pickerHighlight: Color(0xFF2E3033),
  );

  @override
  AlalayColors copyWith() => this;

  /// Theme switches are instant (no animated blend between palettes).
  @override
  AlalayColors lerp(ThemeExtension<AlalayColors>? other, double t) =>
      other is AlalayColors && t >= 0.5 ? other : this;
}

extension AlalayColorsX on BuildContext {
  /// The current theme's colours.
  AlalayColors get colors =>
      Theme.of(this).extension<AlalayColors>() ?? AlalayColors.light;
}
