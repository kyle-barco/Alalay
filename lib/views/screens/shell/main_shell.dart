import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/home_controller.dart';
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

  static const List<(IconData, IconData, String)> _tabs = [
    (Icons.home_outlined, Icons.home, StringsFil.tabHome),
    (
      Icons.collections_bookmark_outlined,
      Icons.collections_bookmark,
      StringsFil.tabLibrary,
    ),
    (Icons.mic_none, Icons.mic, StringsFil.tabLai),
    (Icons.apps_outlined, Icons.apps, StringsFil.tabFeatures),
    (Icons.person_outline, Icons.person, StringsFil.tabProfile),
  ];

  @override
  Widget build(BuildContext context) {
    // Labels follow the calibrated size but never push the bar off screen;
    // each label also shrinks to fit its slot.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: Material(
        elevation: 12,
        color: AlalayTheme.surface,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: AlalayTheme.tabBarHeight,
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: _TabButton(
                      key: ValueKey('tab-${AppTab.values[i].name}'),
                      icon: i == index ? _tabs[i].$2 : _tabs[i].$1,
                      label: _tabs[i].$3,
                      selected: i == index,
                      isLai: i == AppTab.lai.index,
                      onTap: () => onSelect(i),
                    ),
                  ),
              ],
            ),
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

  final IconData icon;
  final String label;
  final bool selected;
  final bool isLai;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AlalayTheme.primary : AlalayTheme.ink;
    final iconWidget = isLai
        ? Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AlalayTheme.confirm,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AlalayTheme.primary : AlalayTheme.surface,
                width: 3,
              ),
            ),
            child: Icon(icon, color: AlalayTheme.onPrimary, size: 32),
          )
        : Icon(icon, color: color, size: 32);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          // A bar under the selected tab: selection is never colour only.
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: selected ? AlalayTheme.primary : Colors.transparent,
                width: 4,
              ),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(child: FittedBox(child: iconWidget)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 15,
                    color: color,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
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
