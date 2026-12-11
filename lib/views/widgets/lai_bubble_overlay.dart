import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/assistant_bubble_controller.dart';
import '../../controllers/lai_controller.dart';
import '../../controllers/shell_controller.dart';
import '../../models/parsed_intent.dart';
import '../../routes/app_routes.dart';
import '../../utils/strings_fil.dart';
import 'caption_view.dart';
import 'confirm_card.dart';
import 'listening_card.dart';
import 'urgent_alert_sheet.dart';

/// Lies over every screen (from `MaterialApp.builder`):
/// - Lai's floating message, grown from the navbar Lai button and shrunk
///   back into it (CC-01, CC-02), with Oo / Hindi when Lai asks (CC-03);
/// - the small listening card (CH-01, CH-02);
/// - the urgent call sheet, on whatever screen is showing (CH-11), and
///   "buksan ang ..." requests.
class LaiBubbleOverlay extends StatefulWidget {
  const LaiBubbleOverlay({super.key, required this.child});

  /// The navigator with the app's screens.
  final Widget child;

  @override
  State<LaiBubbleOverlay> createState() => _LaiBubbleOverlayState();
}

class _LaiBubbleOverlayState extends State<LaiBubbleOverlay>
    with WidgetsBindingObserver {
  late final LaiController _lai = context.read<LaiController>();
  late final AssistantBubbleController _bubble = context
      .read<AssistantBubbleController>();
  bool _sheetOpen = false;

  /// How far the message is being dragged (down is positive).
  double _drag = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppRoutes.observer.top.addListener(_onRoute);
    AppRoutes.observer.popupOpen.addListener(_onRoute);
    _lai.addListener(_onLai);
    _onRoute();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppRoutes.observer.top.removeListener(_onRoute);
    AppRoutes.observer.popupOpen.removeListener(_onRoute);
    _lai.removeListener(_onLai);
    super.dispose();
  }

  /// Listening stops when the app goes to the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _lai.listening) {
      _lai.cancelListening();
    }
  }

  /// The navigator reports pushes while it builds, so the change is
  /// passed on after the frame.
  void _onRoute() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncRoute());
  }

  void _syncRoute() {
    if (!mounted) return;
    final top = AppRoutes.observer.top.value;
    _bubble.setScreen(
      onShell: top == null || top == AppRoutes.home,
      inSetup: top == AppRoutes.setup,
      popupOpen: AppRoutes.observer.popupOpen.value,
    );
  }

  void _onLai() {
    if (!mounted) return;
    _openRequested();
    _handleBackRequested();
    // CH-11: the call buttons appear on whatever screen is showing.
    final nav = AppRoutes.navigatorKey.currentContext;
    if (_lai.urgent && !_sheetOpen && nav != null) {
      _sheetOpen = true;
      UrgentAlertSheet.show(
        nav,
        hasFamilyPhone: _lai.hasFamilyPhone,
        onCallFamily: _lai.callFamily,
        onCall911: _lai.call911,
      ).whenComplete(() {
        _sheetOpen = false;
        _lai.dismissUrgent();
      });
    }
  }

  /// "Buksan ang Paalala": switches tab or opens the screen, once.
  void _openRequested() {
    final screen = _lai.screenRequest;
    if (screen == null) return;
    _lai.clearScreenRequest();
    final tab = ShellController.tabFor(screen);
    if (tab != null) {
      final nav = AppRoutes.navigatorKey.currentState;
      if (nav != null && nav.canPop()) {
        nav.popUntil((route) => route.isFirst);
      }
      context.read<ShellController>().select(tab);
      return;
    }
    final route = switch (screen) {
      AppScreen.basahin => AppRoutes.basahin,
      AppScreen.paalala => AppRoutes.paalala,
      AppScreen.sanayin => AppRoutes.sanayin,
      AppScreen.settings => AppRoutes.settings,
      _ => AppRoutes.pamilya,
    };
    AppRoutes.navigatorKey.currentState?.pushNamed(route);
  }

  /// "Balik tayo": pops the top pushed route, or returns to the previous tab.
  void _handleBackRequested() {
    if (!_lai.backRequest) return;
    _lai.clearBackRequest();
    final nav = AppRoutes.navigatorKey.currentState;
    if (nav != null && nav.canPop()) {
      nav.pop();
      return;
    }
    context.read<ShellController>().goBackToPreviousTab();
  }

  void _onDragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final down =
        _drag > AlalayTheme.bubbleDragDistance ||
        v > AlalayTheme.bubbleDragVelocity;
    final up =
        _drag < -AlalayTheme.bubbleDragDistance ||
        v < -AlalayTheme.bubbleDragVelocity;
    setState(() => _drag = 0);
    if (down) {
      _bubble.dismiss();
    } else if (up) {
      _bubble.openChat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = context.watch<AssistantBubbleController>();
    final listening = context.select<LaiController, bool>((l) => l.listening);
    final heard = context.select<LaiController, String>((l) => l.heard);
    final media = MediaQuery.of(context);
    final reduce = media.disableAnimations;
    final bottom =
        media.viewInsets.bottom +
        media.padding.bottom +
        (b.onShell
            ? AlalayTheme.tabBarHeight + AlalayTheme.laiRaise
            : AlalayTheme.bubbleBottomClear) +
        AlalayTheme.space8;
    final bubble = b.visible
        ? Transform.translate(
            key: const ValueKey('lai-bubble'),
            offset: Offset(0, _drag > 0 ? _drag : _drag / 2),
            child: GestureDetector(
              onVerticalDragUpdate: (d) =>
                  setState(() => _drag += d.primaryDelta ?? 0),
              onVerticalDragEnd: _onDragEnd,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: media.size.height * AlalayTheme.bubbleMaxHeight,
                ),
                child: Semantics(
                  hint: StringsFil.captionDragHint,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Flexible(
                        child: CaptionView(
                          text: b.text,
                          speaking: b.speaking,
                          action: b.action,
                          onTap: b.tap,
                          floating: true,
                        ),
                      ),
                      if (b.asking) ...[
                        const SizedBox(height: AlalayTheme.space8),
                        StackedAnswers(onYes: _lai.confirm, onNo: _lai.cancel),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          )
        : const SizedBox.shrink(key: ValueKey('no-bubble'));
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: AlalayTheme.gutter,
          right: AlalayTheme.gutter,
          bottom: bottom,
          child: Material(
            type: MaterialType.transparency,
            child: _GrowFromLai(reduce: reduce, child: bubble),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !listening,
            child: Material(
              type: MaterialType.transparency,
              child: _GrowFromLai(
                reduce: reduce,
                child: listening
                    ? ListeningCard(
                        key: const ValueKey('listening'),
                        heard: heard,
                        onDone: _lai.stopListening,
                        onCancel: _lai.cancelListening,
                        onOpenChat: _bubble.openChat,
                      )
                    : const SizedBox.shrink(key: ValueKey('not-listening')),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Grows its child out of the bottom centre (the navbar Lai button) and
/// shrinks it back there; only a fade when the phone asks for less motion.
class _GrowFromLai extends StatelessWidget {
  const _GrowFromLai({required this.reduce, required this.child});

  final bool reduce;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AlalayTheme.motionSlow,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.bottomCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) {
        final fade = FadeTransition(opacity: animation, child: child);
        if (reduce) return fade;
        return ScaleTransition(
          alignment: Alignment.bottomCenter,
          scale: Tween<double>(begin: 0.2, end: 1).animate(animation),
          child: fade,
        );
      },
      child: child,
    );
  }
}
