import 'package:flutter/material.dart';

import '../../../core/models/media_item.dart';
import '../../../core/models/media_key.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/archive_layout.dart';
import '../../auth/application/auth_scope.dart';
import '../../home/presentation/home_screen.dart';
import '../../library/application/library_scope.dart';
import '../../library/presentation/library_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../search/presentation/search_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.loadLibraryMedia});

  final Future<MediaItem> Function(MediaKey)? loadLibraryMedia;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  bool _guestPromptShown = false;

  List<Widget> get _screens => [
    HomeScreen(onOpenLibrary: () => _select(2)),
    const SearchScreen(),
    LibraryScreen(loadMedia: widget.loadLibraryMedia),
    const ProfileScreen(),
  ];
  static const _destinations = [
    (label: 'Home', icon: Icons.home_outlined, selected: Icons.home),
    (label: 'Search', icon: Icons.search, selected: Icons.search),
    (
      label: 'Library',
      icon: Icons.video_library_outlined,
      selected: Icons.video_library,
    ),
    (label: 'Profile', icon: Icons.person_outline, selected: Icons.person),
  ];

  void _select(int index) => setState(() => _selectedIndex = index);

  @override
  Widget build(BuildContext context) {
    final library = LibraryScope.of(context);
    final auth = AuthScope.maybeOf(context);
    if (!_guestPromptShown &&
        auth != null &&
        !library.accountLibrary &&
        library.successfulAdditions > 0) {
      _guestPromptShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !library.disposed) _showGuestPrompt();
      });
    }
    final screens = _screens;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final wide =
        MediaQuery.sizeOf(context).width >= ArchiveLayout.railBreakpoint;
    final rail = wide && scale <= 1.6;
    return Scaffold(
      body: Row(
        children: [
          if (rail)
            NavigationRail(
              labelType: NavigationRailLabelType.all,
              minWidth: 86,
              groupAlignment: -.82,
              selectedIndex: _selectedIndex,
              onDestinationSelected: _select,
              destinations: [
                for (final destination in _destinations)
                  NavigationRailDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selected),
                    label: Text(destination.label),
                  ),
              ],
            ),
          if (rail) const VerticalDivider(width: 1),
          Expanded(
            key: const ValueKey('destination-content'),
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                for (var index = 0; index < screens.length; index++)
                  ExcludeFocus(
                    excluding: index != _selectedIndex,
                    child: TickerMode(
                      enabled: index == _selectedIndex,
                      child: ExcludeSemantics(
                        excluding: index != _selectedIndex,
                        child: screens[index],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: rail
          ? null
          : NavigationBar(
              animationDuration: ArchiveLayout.transition(context),
              selectedIndex: _selectedIndex,
              onDestinationSelected: _select,
              destinations: [
                for (final destination in _destinations)
                  NavigationDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selected),
                    label: destination.label,
                  ),
              ],
            ),
    );
  }

  Future<void> _showGuestPrompt() async {
    final signIn = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Theme(
        data: AppTheme.dark,
        child: Material(
          color: AppTheme.dark.colorScheme.surface,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bookmark_outline,
                    size: 36,
                    color: AppTheme.dark.colorScheme.primary,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Make it yours.',
                    style: AppTheme.dark.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    "You're browsing as a guest. Sign in to keep your watchlist, ratings, and progress saved.",
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Guest changes are lost when this session ends.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Sign in'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Continue as guest'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (signIn == true && mounted) {
      Navigator.pushNamed(context, AppRoutes.signIn);
    }
  }
}
