import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/library_provider.dart';
import '../services/player_service.dart';
import '../models/track.dart';
import '../theme/app_theme.dart';
import '../widgets/track_widgets.dart';

class PlaylistScreen extends StatelessWidget {
  final Playlist playlist;
  const PlaylistScreen({super.key, required this.playlist});

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final player = context.watch<PlayerService>();
    final pl = lib.playlists.firstWhere(
      (p) => p.id == playlist.id,
      orElse: () => playlist,
    );

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: CustomScrollView(
        slivers: [
          // ── App Bar ────────────────────────────────────────────
          SliverAppBar(
            backgroundColor: AppTheme.bg,
            expandedHeight: 220,
            pinned: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new,
                  color: AppTheme.t1, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (pl.id != 'liked')
                IconButton(
                  icon: const Icon(Icons.edit_outlined,
                      color: AppTheme.t2, size: 22),
                  onPressed: () => _showRenameDialog(context, lib, pl),
                ),
              if (pl.id != 'liked')
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: AppTheme.t3, size: 22),
                  onPressed: () => _confirmDelete(context, lib, pl),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                pl.name,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.t1),
              ),
              titlePadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Mosaic art from first 4 tracks
                  _PlaylistArtMosaic(tracks: pl.tracks),
                  // Gradient overlay
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, AppTheme.bg],
                        stops: [0.3, 1.0],
                      ),
                    ),
                  ),
                  // Emoji center when empty
                  if (pl.tracks.isEmpty)
                    Center(
                      child: Text(
                        pl.emoji ?? '🎵',
                        style: const TextStyle(fontSize: 72),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── Stats + Play button ────────────────────────────────
          if (pl.tracks.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Text(
                      '${pl.tracks.length} tracks',
                      style: const TextStyle(fontSize: 12, color: AppTheme.t3),
                    ),
                    const Spacer(),
                    // Shuffle play button
                    GestureDetector(
                      onTap: () {
                        final shuffled = List<Track>.from(pl.tracks)..shuffle();
                        player.playTrack(shuffled.first,
                            queue: shuffled, index: 0);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 9),
                        decoration: BoxDecoration(
                          color: AppTheme.crimson,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                                color: AppTheme.crimson.withOpacity(0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4)),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.shuffle_rounded,
                                color: Colors.white, size: 16),
                            SizedBox(width: 6),
                            Text('Shuffle',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Play all button
                    GestureDetector(
                      onTap: () => player.playTrack(
                          pl.tracks.first,
                          queue: pl.tracks,
                          index: 0),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppTheme.bg3,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: const Icon(Icons.play_arrow_rounded,
                            color: AppTheme.t1, size: 22),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ── Empty state ────────────────────────────────────────
          if (pl.tracks.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.queue_music, color: AppTheme.t4, size: 52),
                    SizedBox(height: 14),
                    Text('This playlist is empty',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.t2)),
                    SizedBox(height: 4),
                    Text('Search for tracks and like them to add here',
                        style: TextStyle(fontSize: 13, color: AppTheme.t3),
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            )
          else ...[
            // ── Track list ─────────────────────────────────────
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => Dismissible(
                  key: ValueKey(pl.tracks[i].id),
                  direction: pl.id != 'liked'
                      ? DismissDirection.endToStart
                      : DismissDirection.none,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    color: AppTheme.crimson.withOpacity(0.15),
                    child: const Icon(Icons.remove_circle_outline,
                        color: AppTheme.crimson),
                  ),
                  onDismissed: (_) =>
                      lib.removeTrackFromPlaylist(pl.id, pl.tracks[i].id),
                  child: TrackRow(
                    track: pl.tracks[i],
                    queue: pl.tracks,
                    index: i,
                    showIndex: true,
                    onMoreTap: pl.id != 'liked'
                        ? () => _showTrackOptions(
                            context, lib, pl, pl.tracks[i])
                        : null,
                  ),
                ),
                childCount: pl.tracks.length,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ],
      ),
    );
  }

  Future<void> _showRenameDialog(
      BuildContext context, LibraryProvider lib, Playlist pl) async {
    final ctrl = TextEditingController(text: pl.name);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bg2,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Rename Playlist',
            style: TextStyle(
                color: AppTheme.t1, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: AppTheme.t1),
          decoration: const InputDecoration(
            border: OutlineInputBorder(
                borderSide: BorderSide(color: AppTheme.border)),
            focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: AppTheme.crimson)),
            enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: AppTheme.border)),
            fillColor: AppTheme.bg3,
            filled: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                const Text('Cancel', style: TextStyle(color: AppTheme.t3)),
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
                lib.renamePlaylist(pl.id, ctrl.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, LibraryProvider lib, Playlist pl) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bg2,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Playlist',
            style: TextStyle(
                color: AppTheme.t1, fontWeight: FontWeight.w700)),
        content: Text(
          'Delete "${pl.name}"? This cannot be undone.',
          style: const TextStyle(color: AppTheme.t2, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child:
                const Text('Cancel', style: TextStyle(color: AppTheme.t3)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.crimson,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      lib.deletePlaylist(pl.id);
      Navigator.pop(context);
    }
  }

  void _showTrackOptions(BuildContext context, LibraryProvider lib,
      Playlist pl, Track track) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bg2,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.bg4,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(track.name,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.t1)),
            Text(track.artist,
                style:
                    const TextStyle(fontSize: 12, color: AppTheme.t3)),
            const SizedBox(height: 16),
            const Divider(color: AppTheme.border, height: 1),
            ListTile(
              leading: const Icon(Icons.remove_circle_outline,
                  color: AppTheme.crimson),
              title: const Text('Remove from playlist',
                  style: TextStyle(color: AppTheme.crimson)),
              onTap: () {
                Navigator.pop(context);
                lib.removeTrackFromPlaylist(pl.id, track.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.close, color: AppTheme.t3),
              title: const Text('Cancel',
                  style: TextStyle(color: AppTheme.t2)),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Mosaic art widget ────────────────────────────────────────────────────────

class _PlaylistArtMosaic extends StatelessWidget {
  final List<Track> tracks;
  const _PlaylistArtMosaic({required this.tracks});

  @override
  Widget build(BuildContext context) {
    final urls = tracks
        .where((t) => t.imageUrl != null)
        .map((t) => t.imageUrl!)
        .take(4)
        .toList();

    if (urls.isEmpty) return const SizedBox.shrink();

    if (urls.length == 1) {
      return Image.network(urls[0], fit: BoxFit.cover);
    }

    return GridView.count(
      crossAxisCount: 2,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      mainAxisSpacing: 1,
      crossAxisSpacing: 1,
      children: List.generate(
        4,
        (i) => i < urls.length
            ? Image.network(urls[i], fit: BoxFit.cover)
            : Container(color: AppTheme.bg3),
      ),
    );
  }
}
