import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/player_service.dart';
import '../providers/library_provider.dart';
import '../models/track.dart';
import '../theme/app_theme.dart';

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});
  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen>
    with TickerProviderStateMixin {
  bool _seeking = false;
  double _seekValue = 0;

  late AnimationController _artPulse;
  late AnimationController _slideIn;
  late Animation<double> _slideAnim;

  @override
  void initState() {
    super.initState();
    _artPulse = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 3),
        lowerBound: 0.97,
        upperBound: 1.0);

    _slideIn = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _slideAnim =
        CurvedAnimation(parent: _slideIn, curve: Curves.easeOut);
    _slideIn.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final player = context.read<PlayerService>();
      if (player.isPlaying) _artPulse.repeat(reverse: true);
      player.addListener(_onPlayerChanged);
    });
  }

  void _onPlayerChanged() {
    final player = context.read<PlayerService>();
    if (player.isPlaying && !_artPulse.isAnimating) {
      _artPulse.repeat(reverse: true);
    } else if (!player.isPlaying && _artPulse.isAnimating) {
      _artPulse.stop();
      _artPulse.animateTo(0.97);
    }
  }

  @override
  void dispose() {
    final player = context.read<PlayerService>();
    player.removeListener(_onPlayerChanged);
    _artPulse.dispose();
    _slideIn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final lib = context.watch<LibraryProvider>();
    final track = player.current;

    if (track == null) {
      return const Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(
            child: Text('Nothing playing',
                style: TextStyle(color: AppTheme.t3))),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppTheme.bg,
        body: Stack(
          children: [
            // Dynamic background blur from album art
            if (track.imageUrl != null)
              Positioned.fill(
                child: Opacity(
                  opacity: 0.12,
                  child: CachedNetworkImage(
                    imageUrl: track.imageUrl!,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),

            // Dark overlay
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xCC080808),
                      Color(0xFF080808),
                    ],
                  ),
                ),
              ),
            ),

            // Content
            AnimatedBuilder(
              animation: _slideAnim,
              builder: (_, child) => FadeTransition(
                opacity: _slideAnim,
                child: child,
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    _Header(),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Column(
                          children: [
                            const SizedBox(height: 16),

                            // Album Art
                            Expanded(
                              flex: 5,
                              child: Center(
                                child: AnimatedBuilder(
                                  animation: _artPulse,
                                  builder: (_, child) => Transform.scale(
                                    scale: _artPulse.value,
                                    child: child,
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color:
                                              AppTheme.crimson.withOpacity(0.25),
                                          blurRadius: 40,
                                          offset: const Offset(0, 16),
                                        ),
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.5),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: AspectRatio(
                                        aspectRatio: 1,
                                        child: track.imageUrl != null
                                            ? CachedNetworkImage(
                                                imageUrl: track.imageUrl!,
                                                fit: BoxFit.cover,
                                                placeholder: (_, __) =>
                                                    Container(
                                                        color: AppTheme.bg3),
                                                errorWidget: (_, __, ___) =>
                                                    _ArtFallback(track: track),
                                              )
                                            : _ArtFallback(track: track),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 28),

                            // Track info + like
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        track.name,
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.t1,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        track.artist,
                                        style: const TextStyle(
                                            fontSize: 15,
                                            color: AppTheme.t3),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => lib.toggleLike(track),
                                  child: AnimatedSwitcher(
                                    duration:
                                        const Duration(milliseconds: 200),
                                    child: Icon(
                                      lib.isLiked(track.id)
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      key: ValueKey(lib.isLiked(track.id)),
                                      color: lib.isLiked(track.id)
                                          ? AppTheme.crimson
                                          : AppTheme.t3,
                                      size: 26,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Progress
                            _SeekBar(
                              player: player,
                              seeking: _seeking,
                              seekValue: _seekValue,
                              onSeekStart: (v) =>
                                  setState(() {
                                    _seeking = true;
                                    _seekValue = v;
                                  }),
                              onSeekUpdate: (v) =>
                                  setState(() => _seekValue = v),
                              onSeekEnd: (v) async {
                                await player.seekTo(v);
                                setState(() => _seeking = false);
                              },
                            ),

                            const SizedBox(height: 24),

                            // Controls
                            _Controls(player: player),

                            const SizedBox(height: 24),

                            // Bottom extras
                            _BottomExtras(player: player, track: track),

                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.keyboard_arrow_down,
                  color: AppTheme.t2, size: 30),
            ),
            const Spacer(),
            const Text(
              'NOW PLAYING',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.t3,
                  letterSpacing: 1.5),
            ),
            const Spacer(),
            IconButton(
              onPressed: () => _showQueueSheet(context),
              icon: const Icon(Icons.queue_music,
                  color: AppTheme.t2, size: 24),
            ),
          ],
        ),
      );

  void _showQueueSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bg2,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, sc) {
          final player = ctx.watch<PlayerService>();
          return Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Queue',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.t1)),
              ),
              const Divider(color: AppTheme.border, height: 1),
              Expanded(
                child: ListView.builder(
                  controller: sc,
                  itemCount: player.queue.length,
                  itemBuilder: (_, i) {
                    final t = player.queue[i];
                    final isCurrent = i == player.queueIndex;
                    return ListTile(
                      tileColor: isCurrent
                          ? AppTheme.crimsonSoft
                          : Colors.transparent,
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: t.imageUrl != null
                            ? Image.network(t.imageUrl!,
                                width: 40,
                                height: 40,
                                fit: BoxFit.cover)
                            : Container(
                                width: 40,
                                height: 40,
                                color: AppTheme.bg3),
                      ),
                      title: Text(t.name,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color:
                                  isCurrent ? AppTheme.crimson : AppTheme.t1),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      subtitle: Text(t.artist,
                          style: const TextStyle(
                              fontSize: 11, color: AppTheme.t3),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      onTap: () =>
                          player.playTrack(t, index: i),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SeekBar extends StatelessWidget {
  final PlayerService player;
  final bool seeking;
  final double seekValue;
  final Function(double) onSeekStart;
  final Function(double) onSeekUpdate;
  final Function(double) onSeekEnd;

  const _SeekBar({
    required this.player,
    required this.seeking,
    required this.seekValue,
    required this.onSeekStart,
    required this.onSeekUpdate,
    required this.onSeekEnd,
  });

  @override
  Widget build(BuildContext context) {
    final progress = seeking ? seekValue : player.progress;
    final pos = seeking
        ? Duration(
            milliseconds: ((player.duration?.inMilliseconds ?? 0) * seekValue)
                .round())
        : player.position;
    final dur = player.duration ?? Duration.zero;

    return Column(
      children: [
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppTheme.crimson,
            inactiveTrackColor: AppTheme.bg4,
            thumbColor: AppTheme.crimson,
            thumbShape:
                const RoundSliderThumbShape(enabledThumbRadius: 7),
            trackHeight: 4,
            overlayShape: SliderComponentShape.noOverlay,
          ),
          child: Slider(
            value: progress.clamp(0.0, 1.0),
            onChangeStart: (v) => onSeekStart(v),
            onChanged: (v) => onSeekUpdate(v),
            onChangeEnd: (v) => onSeekEnd(v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(player.formatDuration(pos),
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.t3)),
              Text(player.formatDuration(dur),
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.t3)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  final PlayerService player;
  const _Controls({required this.player});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Shuffle
          GestureDetector(
            onTap: player.toggleShuffle,
            child: Icon(
              Icons.shuffle,
              color:
                  player.shuffle ? AppTheme.crimson : AppTheme.t3,
              size: 22,
            ),
          ),

          // Previous
          GestureDetector(
            onTap: player.previous,
            child: const Icon(Icons.skip_previous,
                color: AppTheme.t1, size: 36),
          ),

          // Play/Pause
          GestureDetector(
            onTap: player.togglePlay,
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppTheme.crimson,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: AppTheme.crimson.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 6)),
                ],
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                child: Icon(
                  player.isPlaying ? Icons.pause : Icons.play_arrow,
                  key: ValueKey(player.isPlaying),
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
          ),

          // Next
          GestureDetector(
            onTap: player.next,
            child: const Icon(Icons.skip_next,
                color: AppTheme.t1, size: 36),
          ),

          // Repeat
          GestureDetector(
            onTap: player.cycleRepeat,
            child: Stack(
              children: [
                Icon(
                  player.repeat == RepeatMode.one
                      ? Icons.repeat_one
                      : Icons.repeat,
                  color: player.repeat != RepeatMode.off
                      ? AppTheme.crimson
                      : AppTheme.t3,
                  size: 22,
                ),
              ],
            ),
          ),
        ],
      );
}

class _BottomExtras extends StatelessWidget {
  final PlayerService player;
  final Track track;
  const _BottomExtras({required this.player, required this.track});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Source badge
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.bg3,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  track.source == TrackSource.youtube
                      ? Icons.smart_display_outlined
                      : track.source == TrackSource.spotify
                          ? Icons.music_note
                          : Icons.public,
                  size: 12,
                  color: AppTheme.t3,
                ),
                const SizedBox(width: 4),
                Text(
                  track.source == TrackSource.youtube
                      ? 'YouTube'
                      : track.source == TrackSource.spotify
                          ? 'Spotify'
                          : 'Jamendo',
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.t3),
                ),
              ],
            ),
          ),

          // Volume slider
          SizedBox(
            width: 120,
            child: Row(
              children: [
                const Icon(Icons.volume_down,
                    color: AppTheme.t3, size: 16),
                Expanded(
                  child: SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: AppTheme.t2,
                      inactiveTrackColor: AppTheme.bg4,
                      thumbColor: AppTheme.t1,
                      thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 5),
                      trackHeight: 2,
                      overlayShape: SliderComponentShape.noOverlay,
                    ),
                    child: Slider(
                      value: player.player.volume,
                      onChanged: player.setVolume,
                    ),
                  ),
                ),
                const Icon(Icons.volume_up,
                    color: AppTheme.t3, size: 16),
              ],
            ),
          ),
        ],
      );
}

class _ArtFallback extends StatelessWidget {
  final Track track;
  const _ArtFallback({required this.track});
  @override
  Widget build(BuildContext context) => Container(
        color: AppTheme.bg3,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              track.name.isNotEmpty ? track.name[0].toUpperCase() : '♪',
              style: const TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.crimson),
            ),
          ],
        ),
      );
}
