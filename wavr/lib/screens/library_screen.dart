import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/library_provider.dart';
import '../services/player_service.dart';
import '../models/track.dart';
import '../theme/app_theme.dart';
import '../widgets/track_widgets.dart';
import 'playlist_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 16, 16, 0),
            color: AppTheme.bg,
            child: Row(
              children: [
                const Expanded(
                  child: Text('Your Library',
                      style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.t1)),
                ),
                _IconBtn(
                  icon: Icons.add,
                  onTap: () => _showCreatePlaylistDialog(context),
                ),
              ],
            ),
          ),

          // Tabs
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.bg2,
                borderRadius: BorderRadius.circular(10),
              ),
              child: TabBar(
                controller: _tabs,
                labelColor: AppTheme.t1,
                unselectedLabelColor: AppTheme.t3,
                labelStyle:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                indicator: BoxDecoration(
                  color: AppTheme.crimson,
                  borderRadius: BorderRadius.circular(8),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                padding: const EdgeInsets.all(4),
                tabs: const [
                  Tab(text: 'Playlists'),
                  Tab(text: 'Liked'),
                  Tab(text: 'Recent'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),

          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _PlaylistsTab(),
                _LikedTab(),
                _RecentTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreatePlaylistDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bg2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('New Playlist',
            style:
                TextStyle(color: AppTheme.t1, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: AppTheme.t1),
          decoration: const InputDecoration(
            hintText: 'Playlist name',
            hintStyle: TextStyle(color: AppTheme.t3),
            border: OutlineInputBorder(
              borderSide: BorderSide(color: AppTheme.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: AppTheme.crimson),
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: AppTheme.border),
            ),
            fillColor: AppTheme.bg3,
            filled: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.t3)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.crimson,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                context.read<LibraryProvider>().createPlaylist(ctrl.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

// ── Playlists Tab ─────────────────────────────────────────────────────────────

class _PlaylistsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      itemCount: lib.playlists.length,
      itemBuilder: (ctx, i) {
        final pl = lib.playlists[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PlaylistScreen(playlist: pl)),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            tileColor: AppTheme.bg2,
            leading: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: pl.id == 'liked'
                    ? AppTheme.crimsonSoft
                    : AppTheme.bg3,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(
                pl.emoji ?? '🎵',
                style: const TextStyle(fontSize: 22),
              ),
            ),
            title: Text(
              pl.name,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.t1),
            ),
            subtitle: Text(
              '${pl.tracks.length} tracks',
              style: const TextStyle(fontSize: 12, color: AppTheme.t3),
            ),
            trailing: const Icon(Icons.chevron_right,
                color: AppTheme.t4, size: 20),
          ),
        );
      },
    );
  }
}

// ── Liked Tab ─────────────────────────────────────────────────────────────────

class _LikedTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final tracks = lib.likedTracks;

    if (tracks.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border, color: AppTheme.t4, size: 48),
            SizedBox(height: 12),
            Text('No liked songs yet',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.t2)),
            SizedBox(height: 4),
            Text('Heart any track to save it here',
                style: TextStyle(fontSize: 13, color: AppTheme.t3)),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: tracks.length,
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemBuilder: (ctx, i) => TrackRow(
        track: tracks[i],
        queue: tracks,
        index: i,
        showIndex: true,
      ),
    );
  }
}

// ── Recent Tab ────────────────────────────────────────────────────────────────

class _RecentTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final tracks = player.recent;

    if (tracks.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, color: AppTheme.t4, size: 48),
            SizedBox(height: 12),
            Text('No recent plays',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.t2)),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: tracks.length,
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemBuilder: (ctx, i) => TrackRow(
        track: tracks[i],
        queue: tracks,
        index: i,
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconBtn({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppTheme.bg3,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppTheme.t2, size: 20),
        ),
      );
}
