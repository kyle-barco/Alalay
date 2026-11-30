import 'package:flutter/material.dart';

/// Large-text, high-contrast theme for older eyes.
///
/// * Body text starts at 20 sp; the Setup reading check scales it further
///   through the app-wide `textScaler`.
/// * Every button is at least 64 dp tall (Material's minimum is 48 dp).
/// * Colours always come with text or icons; colour alone never carries
///   meaning.
abstract final class AlalayTheme {
  static const String _font = 'Poppins';
  static const double minButtonHeight = 64;
  static const double gutter = 20;

  // Contrast ratios against the background are above 7:1 (WCAG AAA) for
  // text colours.
  static const Color ink = Color(0xFF1F1914);
  static const Color inkMuted = Color(0xFF3C3632);
  static const Color inkSubtle = Color(0xFF46403B);

  /// Dark header and alert surface.
  static const Color inkDark = Color(0xFF1A1612);
  static const Color background = Color(0xFFFFFBF6);
  static const Color surface = Color(0xFFFFFFFF);

  /// Soft cream behind cards.
  static const Color card = Color(0xFFF5EEE5);

  /// Hairline border on cards; never the only sign of state.
  static const Color outlineSoft = Color(0xFFD5CCC1);

  /// Yellow for the main action and the active state. Text on it is [ink].
  static const Color accent = Color(0xFFFFCE3F);

  /// Dark brand colour for icons and text on light backgrounds.
  static const Color primary = inkDark;
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color confirm = Color(0xFF1E6626);
  static const Color danger = Color(0xFFA51D1D);
  static const Color highlight = Color(0xFFFFE066);

  /// Round icon disc inside big action buttons and cards.
  static const double iconDisc = 64;

  /// Text and icons on [color]: [ink] on light fills, white on dark ones.
  static Color onColor(Color color) =>
      color.computeLuminance() > 0.5 ? ink : onPrimary;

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

  /// Outlined button for destructive actions ("Burahin", "Hindi").
  static ButtonStyle dangerOutlined() => OutlinedButton.styleFrom(
    foregroundColor: danger,
    side: const BorderSide(color: danger, width: borderStrong),
  );

  /// Behind the line being read; ink on it stays above 7:1.
  static const Color highlightPale = Color(0xFFFFF6CC);

  /// Height of the five-tab bar.
  static const double tabBarHeight = 84;

  // Home design (Home-Light.svg, 1 svg unit = 1.331 dp).
  static const Color onDarkMuted = Color(0xFFBEBEBE);
  static const Color headerGradientStart = Color(0xFF484848);
  static const Color headerGradientEnd = Color(0xFF151515);
  static const double headerHeight = 243;
  static const double headerCurve = 29;
  static const double gutterWide = 24;

  /// Home cards: gap between the two action cards, their radius, and the
  /// small icon disc of list cards (Home-Light.png).
  static const double cardGap = 10;
  static const double radiusCardLg = 24;
  static const double discSm = 48;
  static const double discMd = 52;
  static const double avatar = 40;
  static const double avatarLg = 64;
  static const double rowHeight = 64;
  static const double rowDisc = 40;
  static const double listenMic = 72;
  static const double homeCardHeight = 168;

  /// Visual height of small inline pills; the tap area stays 48.
  static const double pillHeight = 44;

  /// Height of the back / title / action row in [PageHeader].
  static const double headerBar = 44;
  static const double radiusAction = 28;
  static const double radiusListCard = 22;
  static const double radiusTabBar = 26;
  static const double laiFab = 64;
  static const double laiRing = 5;
  static const double laiRaise = 22;
  static const double shadowBlur = 12;

  // Motion tokens. Kept short and calm; every animation also collapses to
  // zero length when the device asks for reduced motion (see Motion).
  static const Duration motionFast = Duration(milliseconds: 120);
  static const Duration motionBase = Duration(milliseconds: 220);
  static const Duration motionSlow = Duration(milliseconds: 320);
  static const Curve motionCurve = Curves.easeOutCubic;
  static const double pressScale = 0.97;
  static const double enterOffset = 12;
  static const Color shadow = Color(0x143C2814);
  static const Color outline = Color(0xFF3A3A3A);

  // Tokens measured from the Light design references.
  static const Color divider = Color(0xFFE9E1D7);
  static const Color logoDot = Color(0xFFF5B300);
  static const Color onDarkSoft = Color(0xFFD2C7BA);
  static const Color warningCard = Color(0xFFFBEFD9);
  static const Color warningInk = Color(0xFF734A00);
  static const Color successSoft = Color(0xFFE6F2E6);
  static const Color dangerSoft = Color(0xFFFBE4E4);
  static const Color guardInk = Color(0xFF2F2A25);
  static const Color statusGreen = Color(0xFF3FAF55);

  /// Raised dark surface on dark screens (hint pill, offline pill).
  static const Color cardDark = Color(0xFF2B241E);

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: primary,
      onPrimary: onPrimary,
      secondary: confirm,
      onSecondary: onPrimary,
      error: danger,
      onError: onPrimary,
      surface: surface,
      onSurface: ink,
      outline: outline,
    );

    final textTheme = const TextTheme(
      displaySmall: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      headlineMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      titleMedium: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      titleSmall: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      bodyLarge: TextStyle(fontSize: 17, height: 1.4, color: ink),
      bodyMedium: TextStyle(fontSize: 15, height: 1.4, color: ink),
      bodySmall: TextStyle(fontSize: 13, height: 1.4, color: ink),
      labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      labelMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      labelSmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
    ).apply(fontFamily: _font);

    // Every button in the design references is a pill.
    const buttonShape = StadiumBorder();
    const buttonSize = Size(double.infinity, minButtonHeight);
    const buttonIcon = 26.0;
    const buttonPadding = EdgeInsets.symmetric(horizontal: 24, vertical: 16);

    return ThemeData(
      useMaterial3: true,
      fontFamily: _font,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        centerTitle: true,
        toolbarHeight: 68,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: onPrimary,
        ),
        iconTheme: IconThemeData(size: 32, color: onPrimary),
      ),
      iconTheme: const IconThemeData(size: 32, color: ink),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: ink,
          disabledBackgroundColor: card,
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
          foregroundColor: ink,
          minimumSize: buttonSize,
          iconSize: buttonIcon,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          backgroundColor: surface,
          minimumSize: buttonSize,
          iconSize: buttonIcon,
          padding: buttonPadding,
          shape: buttonShape,
          side: const BorderSide(color: outlineSoft, width: 1),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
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
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusListCard),
        ),
      ),
      // On: yellow track, dark thumb; off: pale track. The state is also
      // written out beside each switch, so it never rests on colour.
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(inkDark),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? accent : outlineSoft,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, minButtonHeight)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? accent : card,
          ),
          foregroundColor: const WidgetStatePropertyAll(ink),
          side: WidgetStateProperty.resolveWith(
            (s) => BorderSide(
              color: s.contains(WidgetState.selected) ? ink : card,
              width: borderThin,
            ),
          ),
          textStyle: WidgetStatePropertyAll(textTheme.labelMedium),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: accent,
        checkmarkColor: ink,
        labelStyle: textTheme.labelMedium?.copyWith(color: ink),
        shape: const StadiumBorder(),
        side: const BorderSide(color: outlineSoft, width: borderThin),
        padding: const EdgeInsets.symmetric(
          horizontal: space12,
          vertical: space8,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          borderSide: BorderSide.none,
        ),
        // The focus ring is the only border, so it is thick and dark.
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          borderSide: const BorderSide(color: ink, width: borderThin * 2),
        ),
        contentPadding: const EdgeInsets.all(20),
        labelStyle: const TextStyle(fontSize: 22),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSheet),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyLarge,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: outlineSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusSheet),
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(color: outlineSoft, thickness: 1.5),
      expansionTileTheme: const ExpansionTileThemeData(
        shape: Border(),
        collapsedShape: Border(),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: accent,
        circularTrackColor: card,
        linearTrackColor: card,
        linearMinHeight: 8,
      ),
      sliderTheme: const SliderThemeData(
        trackHeight: 6,
        activeTrackColor: accent,
        inactiveTrackColor: card,
        thumbColor: accent,
        overlayColor: Color(0x33FFCE3F),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        contentTextStyle: const TextStyle(fontSize: 22, color: onPrimary),
        backgroundColor: inkDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
        ),
      ),
    );
  }
}
