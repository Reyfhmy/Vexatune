import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_strings.dart';
import '../data/changelog.dart';
import '../services/app_state.dart';
import '../widgets/changelog_sheet.dart';
import '../widgets/mini_player.dart';
import '../widgets/vexatune_surface.dart';
import 'stats_screen.dart';
import 'queue_screen.dart';
import 'now_playing_screen.dart';
import 'playlists_screen.dart';
import 'settings_screen.dart';

/// Main shell coordinating swipeable PageView (Library ↔ Playlists ↔ Equalizer ↔ Settings),
/// persistent Mini Player, Bottom Navigation Bar, and expandable Now Playing screen.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final storage = context.read<AppState>().storage;
      if (storage.getLastSeenChangelogBuild() < kAppBuild) {
        storage.saveLastSeenChangelogBuild(kAppBuild);
        showChangelogSheet(context, highlightBuild: kAppBuild);
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNavTap(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _openNowPlaying() {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, __, ___) => const NowPlayingScreen(),
        transitionsBuilder: (_, animation, __, child) {
          final offset = Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ));
          return SlideTransition(position: offset, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final toast = appState.consumeToast();
    if (toast != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(toast),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 128),
          ),
        );
      });
    }

    final strings = AppStrings.of(appState.appLanguage);
    final textColor = appState.themeSettings.textColor;
    final accent = appState.effectiveAccent;
    final hasTrack = appState.currentTrack != null;

    return AmbientOrbBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              PageView(
                key: const PageStorageKey<String>('main_shell_page_view'),
                controller: _pageController,
                onPageChanged: (idx) {
                  if (_currentIndex != idx) {
                    setState(() => _currentIndex = idx);
                  }
                },
                children: [
                  QueueScreen(
                    key: const PageStorageKey('tab_queue'),
                    onBrowseExplore: () => _onNavTap(2),
                  ),
                  const PlaylistsScreen(key: PageStorageKey('tab_playlists')),
                  const StatsScreen(key: PageStorageKey('tab_stats')),
                  const SettingsScreen(key: PageStorageKey('tab_settings')),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasTrack) MiniPlayer(onExpand: _openNowPlaying),
                      VexatuneSurfaceCard(
                        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                        borderRadius: 22,
                        blurSigma: 24,
                        child: NavigationBar(
                          height: 64,
                          elevation: 0,
                          backgroundColor: Colors.transparent,
                          indicatorColor: accent.withOpacity(0.20),
                          selectedIndex: _currentIndex,
                          onDestinationSelected: _onNavTap,
                          labelBehavior:
                              NavigationDestinationLabelBehavior.alwaysShow,
                          destinations: [
                            NavigationDestination(
                              icon: Icon(
                                Icons.queue_music_outlined,
                                color: textColor.withOpacity(0.68),
                              ),
                              selectedIcon: Icon(
                                Icons.queue_music_rounded,
                                color: accent,
                              ),
                              label: strings.navQueue,
                            ),
                            NavigationDestination(
                              icon: Icon(
                                Icons.library_music_outlined,
                                color: textColor.withOpacity(0.68),
                              ),
                              selectedIcon: Icon(
                                Icons.library_music_rounded,
                                color: accent,
                              ),
                              label: strings.navPlaylists,
                            ),
                            NavigationDestination(
                              icon: Icon(
                                Icons.explore_outlined,
                                color: textColor.withOpacity(0.68),
                              ),
                              selectedIcon: Icon(
                                Icons.explore_rounded,
                                color: accent,
                              ),
                              label: strings.navExplore,
                            ),
                            NavigationDestination(
                              icon: Icon(
                                Icons.settings_outlined,
                                color: textColor.withOpacity(0.68),
                              ),
                              selectedIcon: Icon(
                                Icons.settings_rounded,
                                color: accent,
                              ),
                              label: strings.navSettings,
                            ),
                          ],
                        ),
                      ),
                    ],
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
