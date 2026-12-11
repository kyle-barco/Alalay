import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/assistant_bubble_controller.dart';
import '../../../controllers/home_controller.dart';
import '../../../controllers/lai_controller.dart';
import '../../../controllers/library_controller.dart';
import '../../../controllers/paalala_controller.dart';
import '../../../controllers/profile_controller.dart';
import '../../../controllers/sanayin_controller.dart';
import '../../../controllers/screen_reader_controller.dart';
import '../../../controllers/shell_controller.dart';
import '../../../utils/strings_fil.dart';
import '../features/features_screen.dart';
import '../home/home_screen.dart';
import '../lai/lai_screen.dart';
import '../library/library_screen.dart';
import '../profile/profile_screen.dart';
import '../../widgets/alalay_icons.dart';

/// The five large tabs: Home, Library, Lai (centre, larger), Mga Gamit,
/// Profile. Always visible; each tab keeps its place while another is open.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final ShellController _shell = context.read<ShellController>();
  AppTab _shown = AppTab.home;

  /// How far the Lai chat page has been pulled up from the navbar Lai
  /// button, 0 (closed) to 1 (open). Presentation only: the tab changes
  /// when the pull is let go far enough.
  late final AnimationController _pull = AnimationController(vsync: this);

  /// Marks the round Lai button so a pull can measure where it sits.
  final GlobalKey _fabKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _shell.addListener(_onTabChanged);
    _shown = _shell.tab;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onEnter(_shown);
      _syncReminders();
    });
  }

  /// Keeps alarms in step with the database (never behind the lock).
  void _syncReminders() {
    if (!mounted) return;
    context.read<PaalalaController>().sync();
    context.read<SanayinController>().sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shell.removeListener(_onTabChanged);
    _pull.dispose();
    super.dispose();
  }

  /// The Library locks again when the app goes to the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      unawaited(context.read<ScreenReaderController>().stop());
      context.read<LibraryController>().relock();
    } else if (state == AppLifecycleState.resumed) {
      _syncReminders();
      // Wi-Fi or data may have changed while the app was away.
      if (_shown == AppTab.lai) _onEnter(AppTab.lai);
    }
  }

  void _onTabChanged() {
    final next = _shell.tab;
    if (next == _shown) return;
    unawaited(context.read<ScreenReaderController>().stop());
    if (_shown == AppTab.library) context.read<LibraryController>().relock();
    _shown = next;
    _onEnter(next);
  }

  void _onEnter(AppTab tab) {
    if (!mounted) return;
    switch (tab) {
      case AppTab.home:
        context.read<HomeController>().load();
      case AppTab.library:
        context.read<LibraryController>().load();
      case AppTab.profile:
        context.read<ProfileController>().load();
      case AppTab.lai:
        context.read<LaiController>()
          ..resumeChat()
          ..refreshStatus();
      case AppTab.features:
        break;
    }
  }

  /// The distance the pull travels: from the Lai button's resting centre to
  /// the top of the screen. The chat page's top edge runs through the
  /// button's middle, so it comes to rest exactly at the top. Measured when
  /// a pull starts.
  double _travel = 0;

  void _measureTravel() {
    final fab = _fabKey.currentContext?.findRenderObject() as RenderBox?;
    final shell = context.findRenderObject() as RenderBox?;
    if (fab == null || shell == null || !fab.hasSize) {
      _travel = MediaQuery.sizeOf(context).height;
      return;
    }
    _travel = fab
        .localToGlobal(Offset(0, fab.size.height / 2), ancestor: shell)
        .dy;
  }

  /// The Lai button follows the finger exactly; the navbar stays put.
  void _onPullUpdate(double dy) {
    if (_shell.tab == AppTab.lai || _pull.isAnimating) return;
    if (_pull.value == 0) {
      _measureTravel();
      _shell.hideLaiHint();
    }
    if (_travel <= 0) return;
    _pull.value = (_pull.value - dy / _travel).clamp(0.0, 1.0);
  }

  /// Opens the chat when pulled far or fast enough; otherwise slides back.
  Future<void> _onPullEnd(double velocity) async {
    if (_shell.tab == AppTab.lai || _pull.value == 0) return;
    final open =
        _pull.value > AlalayTheme.pullOpenAt ||
        velocity < -AlalayTheme.bubbleDragVelocity;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : AlalayTheme.motionSlow;
    if (!open) {
      await _pull.animateBack(0, duration: duration, curve: Curves.easeOut);
      return;
    }
    await _pull.animateTo(1, duration: duration, curve: Curves.easeOutCubic);
    if (!mounted) return;
    final bubble = context.read<AssistantBubbleController>();
    // The page and its navbar are now where the open chat draws them, so
    // switching tabs in the same frame shows no jump.
    bubble.openChat();
    _pull.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final index = context.select<ShellController, int>((s) => s.index);
    final laiIndex = AppTab.lai.index;
    const pages = [
      HomeScreen(),
      LibraryScreen(),
      LaiScreen(),
      FeaturesScreen(),
      ProfileScreen(),
    ];
    return Scaffold(
      // Like an IndexedStack, but the Lai page can be shown sliding up
      // over the current tab while it is pulled from the navbar.
      body: AnimatedBuilder(
        animation: _pull,
        builder: (context, _) {
          final pulling = _pull.value > 0;
          return Stack(
            fit: StackFit.expand,
            children: [
              for (var i = 0; i < pages.length; i++)
                if (i != laiIndex)
                  Offstage(
                    offstage: i != index,
                    child: TickerMode(enabled: i == index, child: pages[i]),
                  ),
              // The tab behind darkens as the chat page rises over it.
              // Always in the tree, so the pages keep their places.
              IgnorePointer(
                child: ColoredBox(
                  color: AlalayTheme.scrim.withValues(
                    alpha: index == laiIndex
                        ? 0
                        : AlalayTheme.pullDim * _pull.value,
                  ),
                ),
              ),
              // Last, so it slides up over the tab underneath.
              Offstage(
                offstage: index != laiIndex && !pulling,
                child: TickerMode(
                  enabled: index == laiIndex || pulling,
                  child: Transform.translate(
                    offset: Offset(
                      0,
                      index == laiIndex ? 0 : (1 - _pull.value) * _travel,
                    ),
                    // A thin line, the colour of the header's wavy edge, marks the page's top edge while it
                    // rises (always the same widget, so the page keeps its
                    // state).
                    child: DecoratedBox(
                      // A soft shadow above the rising page.
                      decoration: BoxDecoration(
                        boxShadow: [
                          if (pulling && index != laiIndex)
                            BoxShadow(
                              color: context.colors.shadow,
                              blurRadius: AlalayTheme.pullShadowBlur,
                              offset: const Offset(
                                0,
                                -AlalayTheme.pullShadowLift,
                              ),
                            ),
                        ],
                      ),
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: pulling && index != laiIndex
                                  ? context.colors.headerEdge
                                  : Colors.transparent,
                              width: AlalayTheme.borderThin,
                            ),
                          ),
                        ),
                        child: pages[laiIndex],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      // The navbar stays put; only its round Lai button rides up, with the
      // chat page hanging under it like a drawer.
      bottomNavigationBar: _TabBar(
        index: index,
        onSelect: context.read<ShellController>().selectIndex,
        // The Lai button talks to Lai (CH-01); pulling it up or a long
        // press opens the chat page.
        onLaiTap: context.read<AssistantBubbleController>().laiButtonTapped,
        onLaiOpen: context.read<AssistantBubbleController>().openChat,
        onLaiPull: _onPullUpdate,
        onLaiRelease: _onPullEnd,
        pull: _pull,
        travel: () => _travel,
        fabKey: _fabKey,
        hint: context.select<ShellController, bool>((s) => s.laiHint),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.index,
    required this.onSelect,
    required this.onLaiTap,
    required this.onLaiOpen,
    required this.onLaiPull,
    required this.onLaiRelease,
    required this.pull,
    required this.travel,
    required this.fabKey,
    this.hint = false,
  });

  /// Shows a bobbing up-arrow over the Lai button: it can be pulled up.
  final bool hint;

  /// How far the Lai button is pulled up, 0 to 1, over [travel] pixels.
  final Animation<double> pull;
  final double Function() travel;
  final GlobalKey fabKey;

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onLaiTap;
  final VoidCallback onLaiOpen;

  /// The finger moved this far (up is negative) while pulling the Lai button.
  final ValueChanged<double> onLaiPull;

  /// The pull was let go at this vertical speed (up is negative).
  final ValueChanged<double> onLaiRelease;

  void _onLaiDrag(DragUpdateDetails d) => onLaiPull(d.primaryDelta ?? 0);

  void _onLaiDragEnd(DragEndDetails d) => onLaiRelease(d.primaryVelocity ?? 0);

  // Outline icons only: the selected tab is marked by the bold label and
  // the yellow bar, as in TabBar-Light.png.
  static const List<(AlalayGlyph, String)> _tabs = [
    (AlalayGlyph.home, StringsFil.tabHome),
    (AlalayGlyph.book, StringsFil.tabLibrary),
    (AlalayGlyph.mic, StringsFil.tabLai),
    (AlalayGlyph.grid, StringsFil.tabFeatures),
    (AlalayGlyph.user, StringsFil.tabProfile),
  ];

  @override
  Widget build(BuildContext context) {
    // Labels follow the calibrated size but never push the bar off screen;
    // each label also shrinks to fit its slot.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    final laiIndex = AppTab.lai.index;
    final c = context.colors;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AlalayTheme.tabBarHeight + AlalayTheme.laiRaise,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: AlalayTheme.tabBarHeight,
                // Only the bar is a Material: the clear strip above it must
                // let taps through to the page.
                child: Material(
                  color: c.tabBar,
                  elevation: AlalayTheme.elevationRaised,
                  shadowColor: c.shadow,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AlalayTheme.radiusTabBar),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < _tabs.length; i++)
                        Expanded(
                          child: _TabButton(
                            key: ValueKey('tab-${AppTab.values[i].name}'),
                            icon: _tabs[i].$1,
                            label: _tabs[i].$2,
                            selected: i == index,
                            isLai: i == laiIndex,
                            onTap: i == laiIndex ? onLaiTap : () => onSelect(i),
                            onLongPress: i == laiIndex ? onLaiOpen : null,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // "Pull me up": a small yellow chevron bobbing over the Lai button.
              Positioned(
                top:
                    AlalayTheme.laiRaise +
                    AlalayTheme.laiFabDrop -
                    AlalayTheme.laiFab / 2 -
                    AlalayTheme.pullHintDisc -
                    AlalayTheme.pullHintBob -
                    AlalayTheme.space4,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: AnimatedOpacity(
                      opacity: hint && index != laiIndex ? 1 : 0,
                      duration: AlalayTheme.motionBase,
                      child: _PullHint(active: hint && index != laiIndex),
                    ),
                  ),
                ),
              ),
              // The raised round Lai button sits over the centre slot.
              Positioned(
                top:
                    AlalayTheme.laiRaise +
                    AlalayTheme.laiFabDrop -
                    AlalayTheme.laiFab / 2,
                left: 0,
                right: 0,
                child: Center(
                  child: ExcludeSemantics(
                    child: AnimatedBuilder(
                      animation: pull,
                      builder: (context, child) => Transform.translate(
                        offset: Offset(0, -pull.value * travel()),
                        // Lifted off the bar while pulled.
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            // Grows with the pull: clearly lifted.
                            boxShadow: [
                              if (pull.value > 0) ...[
                                BoxShadow(
                                  color: AlalayTheme.scrim.withValues(
                                    alpha:
                                        AlalayTheme.fabLiftAlpha *
                                        math.min(1, pull.value * 4),
                                  ),
                                  blurRadius: AlalayTheme.fabLiftBlur,
                                  spreadRadius: AlalayTheme.fabLiftSpread,
                                  offset: const Offset(
                                    0,
                                    AlalayTheme.fabLiftDrop,
                                  ),
                                ),
                                BoxShadow(
                                  color: AlalayTheme.scrim.withValues(
                                    alpha: AlalayTheme.fabLiftTightAlpha,
                                  ),
                                  blurRadius: AlalayTheme.fabLiftTightBlur,
                                  offset: const Offset(
                                    0,
                                    AlalayTheme.fabLiftTightDrop,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          child: child,
                        ),
                      ),
                      child: GestureDetector(
                        key: const ValueKey('lai-fab'),
                        onTap: onLaiTap,
                        onLongPress: onLaiOpen,
                        onVerticalDragUpdate: _onLaiDrag,
                        onVerticalDragEnd: _onLaiDragEnd,
                        child: Container(
                          key: fabKey,
                          width: AlalayTheme.laiFab,
                          height: AlalayTheme.laiFab,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AlalayTheme.accent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: c.tabBar,
                              width: AlalayTheme.laiRing,
                            ),
                          ),
                          // The mic (a tap talks to Lai, CH-01) on every
                          // tab, an up arrow while pulled. Lai's chat-bubble
                          // face is on Home's "Magsalita" card instead.
                          child: AnimatedBuilder(
                            animation: pull,
                            builder: (context, _) => _FabGlyph(
                              pull.value > 0
                                  ? AlalayGlyph.arrowUp
                                  : AlalayGlyph.mic,
                            ),
                          ),
                        ),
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

class _TabButton extends StatelessWidget {
  const _TabButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.isLai,
    required this.onTap,
    this.onLongPress,
  });

  final AlalayGlyph icon;
  final String label;
  final bool selected;
  final bool isLai;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = selected || isLai ? c.ink : c.inkSubtle;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      hint: isLai ? StringsFil.laiButtonHint : null,
      excludeSemantics: true,
      onLongPress: onLongPress,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox.expand(
          child: Column(
            children: [
              // The Lai icon is the raised button drawn by the bar; its label
              // is larger and bold, and sits lower (TabBar-Light).
              SizedBox(
                height: isLai
                    ? AlalayTheme.tabLaiLabelTop
                    : AlalayTheme.tabIconTop + AlalayTheme.tabIcon,
                child: isLai
                    ? null
                    : Align(
                        alignment: Alignment.bottomCenter,
                        child: AlalayIcon(
                          icon,
                          color: color,
                          size: AlalayTheme.tabIcon,
                        ),
                      ),
              ),
              if (!isLai) const SizedBox(height: AlalayTheme.space4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: isLai ? AlalayTheme.tabLaiLabel : 13,
                    height: 1.2,
                    color: color,
                    fontWeight: selected || isLai
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
              ),
              // Selection is the yellow bar and the bold label, not colour
              // alone.
              if (!isLai)
                Container(
                  width: AlalayTheme.space24,
                  height: AlalayTheme.space4,
                  margin: const EdgeInsets.only(top: AlalayTheme.space4 + 1),
                  decoration: BoxDecoration(
                    color: selected ? AlalayTheme.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(AlalayTheme.space4),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The Lai button's glyph; a new glyph grows in where the old one was
/// (just a swap with reduced motion).
class _FabGlyph extends StatelessWidget {
  const _FabGlyph(this.glyph);

  final AlalayGlyph glyph;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : AlalayTheme.motionBase,
      transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
      child: AlalayIcon(
        glyph,
        key: ValueKey(glyph),
        size: AlalayTheme.laiFabGlyph,
        color: AlalayTheme.onAccent,
      ),
    );
  }
}

/// A yellow up-chevron that bobs while [active] (still with reduced motion).
class _PullHint extends StatefulWidget {
  const _PullHint({required this.active});

  final bool active;

  @override
  State<_PullHint> createState() => _PullHintState();
}

class _PullHintState extends State<_PullHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: AlalayTheme.motionSlow,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_PullHint old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final move = widget.active && !MediaQuery.disableAnimationsOf(context);
    if (move && !_bob.isAnimating) {
      _bob.repeat(reverse: true);
    } else if (!move && _bob.isAnimating) {
      _bob.stop();
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bob,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          0,
          AlalayTheme.pullHintBob *
              (1 - Curves.easeInOut.transform(_bob.value)),
        ),
        child: child,
      ),
      // On a small dark disc so it stands out over any card.
      child: Container(
        width: AlalayTheme.pullHintDisc,
        height: AlalayTheme.pullHintDisc,
        decoration: BoxDecoration(
          color: context.colors.tabBar,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: context.colors.shadow,
              blurRadius: AlalayTheme.pullShadowBlur / 2,
            ),
          ],
        ),
        child: const AlalayIcon(
          AlalayGlyph.chevronUp,
          size: AlalayTheme.pullHintGlyph,
          strokeWidth: AlalayTheme.pullHintStroke,
          color: AlalayTheme.accent,
        ),
      ),
    );
  }
}
