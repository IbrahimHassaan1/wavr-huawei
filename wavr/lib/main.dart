import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'theme/app_theme.dart';
import 'services/api_service.dart';
import 'services/player_service.dart';
import 'services/download_service.dart';
import 'providers/library_provider.dart';

import 'screens/home_screen.dart';
import 'screens/search_screen.dart';
import 'screens/library_screen.dart';
import 'screens/downloads_screen.dart';
import 'screens/settings_screen.dart';

import 'widgets/mini_player_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);

  // Status bar style
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppTheme.bg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  // Background audio
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.wavr.app.channel.audio',
    androidNotificationChannelName: 'Wavr Audio Playback',
    androidNotificationOngoing: true,
    androidShowNotificationBadge: true,
  );

  runApp(const WavrApp());
}

class WavrApp extends StatelessWidget {
  const WavrApp({super.key});

  @override
  Widget build(BuildContext context) {
    final apiService = ApiService();
    return MultiProvider(
      providers: [
        Provider<ApiService>.value(value: apiService),
        ChangeNotifierProvider(create: (_) => PlayerService()),
        ChangeNotifierProxyProvider<ApiService, DownloadService>(
          create: (ctx) => DownloadService(ctx.read<ApiService>()),
          update: (_, api, prev) => prev ?? DownloadService(api),
        ),
        ChangeNotifierProvider(create: (_) => LibraryProvider()),
      ],
      child: MaterialApp(
        title: 'Wavr',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const MainShell(),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with TickerProviderStateMixin {
  int _tab = 0;
  late final PageController _pageCtrl;

  static const _screens = [
    HomeScreen(),
    SearchScreen(),
    LibraryScreen(),
    DownloadsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(initialPage: 0);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _onTabTap(int i) {
    if (_tab == i) return;
    setState(() => _tab = i);
    _pageCtrl.animateToPage(
      i,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: PageView(
        controller: _pageCtrl,
        physics: const NeverScrollableScrollPhysics(),
        children: _screens,
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayerBar(),
          _NavBar(
            currentIndex: _tab,
            onTap: _onTabTap,
            onSettingsTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Custom Nav Bar ────────────────────────────────────────────────────────────

class _NavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onSettingsTap;

  const _NavBar({
    required this.currentIndex,
    required this.onTap,
    required this.onSettingsTap,
  });

  static const _items = [
    (Icons.home_rounded, Icons.home_outlined, 'Home'),
    (Icons.search_rounded, Icons.search_outlined, 'Search'),
    (Icons.library_music_rounded, Icons.library_music_outlined, 'Library'),
    (Icons.download_rounded, Icons.download_outlined, 'Downloads'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62 + MediaQuery.of(context).padding.bottom,
      decoration: const BoxDecoration(
        color: AppTheme.bg1,
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).padding.bottom),
      child: Row(
        children: [
          ..._items.asMap().entries.map((e) {
            final i = e.key;
            final (filledIcon, outlinedIcon, label) = e.value;
            final isActive = i == currentIndex;
            return Expanded(
              child: _NavItem(
                icon: isActive ? filledIcon : outlinedIcon,
                label: label,
                isActive: isActive,
                onTap: () => onTap(i),
              ),
            );
          }),
          // Settings
          Expanded(
            child: _NavItem(
              icon: Icons.settings_outlined,
              label: 'Settings',
              isActive: false,
              onTap: onSettingsTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Active indicator pill
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: isActive ? 36 : 0,
              height: 3,
              margin: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                color: AppTheme.crimson,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Icon(
              icon,
              color: isActive ? AppTheme.crimson : AppTheme.t3,
              size: 22,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? AppTheme.crimson : AppTheme.t3,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
