import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/home_controller.dart';
import '../../../controllers/lai_controller.dart';
import '../../../controllers/library_controller.dart';
import '../../../controllers/paalala_controller.dart';
import '../../../controllers/profile_controller.dart';
import '../../../controllers/sanayin_controller.dart';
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

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  late final ShellController _shell = context.read<ShellController>();
  AppTab _shown = AppTab.home;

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
    super.dispose();
  }

  /// The Library locks again when the app goes to the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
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
        context.read<LaiController>().refreshStatus();
      case AppTab.features:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final index = context.select<ShellController, int>((s) => s.index);
    return Scaffold(
      body: IndexedStack(
        index: index,
        children: const [
          HomeScreen(),
          LibraryScreen(),
          LaiScreen(),
          FeaturesScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: _TabBar(
        index: index,
        onSelect: context.read<ShellController>().selectIndex,
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  // Outline icons only: the selected tab is marked by the bold label and
  // the yellow bar, as in TabBar-Light.png.
  static const List<(AlalayGlyph, String)> _tabs = [
    (AlalayGlyph.home, StringsFil.tabHome),
    (AlalayGlyph.book, StringsFil.tabLibrary),
    (AlalayGlyph.lai, StringsFil.tabLai),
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
                            onTap: () => onSelect(i),
                          ),
                        ),
                    ],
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
                    child: GestureDetector(
                      onTap: () => onSelect(laiIndex),
                      child: Container(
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
                        child: const AlalayIcon(
                          AlalayGlyph.lai,
                          size: AlalayTheme.laiFabGlyph,
                          color: AlalayTheme.onAccent,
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
  });

  final AlalayGlyph icon;
  final String label;
  final bool selected;
  final bool isLai;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = selected || isLai ? c.ink : c.inkSubtle;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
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
