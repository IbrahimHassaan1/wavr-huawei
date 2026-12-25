import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/track.dart';
import '../services/player_service.dart';
import '../providers/library_provider.dart';
import '../theme/app_theme.dart';

// ── Track Row ─────────────────────────────────────────────────────────────────

class TrackRow extends StatelessWidget {
  final Track track;
  final List<Track> queue;
  final int index;
  final bool showIndex;
  final bool compact;
  final VoidCallback? onMoreTap;

  const TrackRow({
    super.key,
    required this.track,
    required this.queue,
    required this.index,
    this.showIndex = false,
    this.compact = false,
    this.onMoreTap,
  });

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final library = context.watch<LibraryProvider>();
    final isPlaying = player.current?.id == track.id && player.isPlaying;
    final isCurrent = player.current?.id == track.id;

    return InkWell(
      onTap: () => context.read<PlayerService>().playTrack(track, queue: queue, index: index),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: EdgeInsets.symmetric(
            horizontal: 12, vertical: compact ? 6 : 8),
        child: Row(
          children: [
            // Index or EQ
            if (showIndex)
              SizedBox(
                width: 28,
                child: isCurrent
                    ? _EqBars(playing: isPlaying)
                    : Text(
                        '${index + 1}',
                        style: TextStyle(
                            fontSize: 12,
                            color: isCurrent ? AppTheme.crimson : AppTheme.t3),
                        textAlign: TextAlign.center,
                      ),
              ),

            // Art
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                width: compact ? 40 : 46,
                height: compact ? 40 : 46,
                child: track.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: track.imageUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(color: AppTheme.bg3),
                        errorWidget: (_, __, ___) => _ArtPlaceholder(
                            char: track.name.isNotEmpty ? track.name[0] : '?'),
                      )
                    : _ArtPlaceholder(
                        char: track.name.isNotEmpty ? track.name[0] : '?'),
              ),
            ),
            const SizedBox(width: 12),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    track.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: isCurrent ? AppTheme.crimson : AppTheme.t1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (track.source == TrackSource.youtube)
                        _SourceBadge('YT', Colors.red),
                      if (track.source == TrackSource.spotify)
                        _SourceBadge('SP', const Color(0xFF1DB954)),
                      if (track.isDownloaded)
                        const Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(Icons.download_done,
                              size: 12, color: AppTheme.crimson),
                        ),
                      Expanded(
                        child: Text(
                          track.artist,
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.t3),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Duration
            if (track.durationSeconds > 0)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  track.durationFormatted,
                  style:
                      const TextStyle(fontSize: 11, color: AppTheme.t3),
                ),
              ),

            // Like
            GestureDetector(
              onTap: () => library.toggleLike(track),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  library.isLiked(track.id)
                      ? Icons.favorite
                      : Icons.favorite_border,
                  size: 18,
                  color: library.isLiked(track.id)
                      ? AppTheme.crimson
                      : AppTheme.t4,
                ),
              ),
            ),

            // More
            if (onMoreTap != null)
              GestureDetector(
                onTap: onMoreTap,
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.more_vert, size: 18, color: AppTheme.t3),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SourceBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _SourceBadge(this.label, this.color);
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(right: 4),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 9, fontWeight: FontWeight.w700, color: color)),
      );
}

class _EqBars extends StatefulWidget {
  final bool playing;
  const _EqBars({required this.playing});
  @override
  State<_EqBars> createState() => _EqBarsState();
}

class _EqBarsState extends State<_EqBars> with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _anims;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
        3,
        (i) => AnimationController(
            vsync: this,
            duration: Duration(milliseconds: 400 + i * 100)));
    _anims = _controllers
        .map((c) => Tween<double>(begin: 0.2, end: 1.0)
            .animate(CurvedAnimation(parent: c, curve: Curves.easeInOut)))
        .toList();
    if (widget.playing) {
      for (var c in _controllers) {
        c.repeat(reverse: true);
      }
    }
  }

  @override
  void didUpdateWidget(_EqBars old) {
    super.didUpdateWidget(old);
    if (widget.playing && !old.playing) {
      for (var c in _controllers) c.repeat(reverse: true);
    } else if (!widget.playing && old.playing) {
      for (var c in _controllers) c.stop();
    }
  }

  @override
  void dispose() {
    for (var c in _controllers) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 16,
        height: 16,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(
              3,
              (i) => AnimatedBuilder(
                    animation: _anims[i],
                    builder: (_, __) => Container(
                      width: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 0.5),
                      height: 16 * _anims[i].value,
                      decoration: BoxDecoration(
                        color: AppTheme.crimson,
                        borderRadius: BorderRadius.circular(1.5),
                      ),
                    ),
                  )),
        ),
      );
}

// ── Track Card ────────────────────────────────────────────────────────────────

class TrackCard extends StatelessWidget {
  final Track track;
  final List<Track> queue;
  final int index;
  final double size;

  const TrackCard({
    super.key,
    required this.track,
    required this.queue,
    required this.index,
    this.size = 148,
  });

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final isCurrent = player.current?.id == track.id;

    return GestureDetector(
      onTap: () =>
          context.read<PlayerService>().playTrack(track, queue: queue, index: index),
      child: SizedBox(
        width: size,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: size,
                    height: size,
                    child: track.imageUrl != null
                        ? CachedNetworkImage(
                            imageUrl: track.imageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                Container(color: AppTheme.bg3),
                            errorWidget: (_, __, ___) => _ArtPlaceholder(
                                char: track.name.isNotEmpty
                                    ? track.name[0]
                                    : '?'),
                          )
                        : _ArtPlaceholder(
                            char: track.name.isNotEmpty ? track.name[0] : '?'),
                  ),
                ),
                if (isCurrent)
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppTheme.crimson,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: AppTheme.crimson.withOpacity(0.5),
                              blurRadius: 8)
                        ],
                      ),
                      child: const Icon(Icons.graphic_eq,
                          size: 18, color: Colors.white),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              track.name,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.t1),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              track.artist,
              style:
                  const TextStyle(fontSize: 11, color: AppTheme.t3),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Art Placeholder ───────────────────────────────────────────────────────────

class _ArtPlaceholder extends StatelessWidget {
  final String char;
  const _ArtPlaceholder({required this.char});

  @override
  Widget build(BuildContext context) => Container(
        color: AppTheme.bg3,
        alignment: Alignment.center,
        child: Text(
          char.toUpperCase(),
          style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AppTheme.crimson.withOpacity(0.6)),
        ),
      );
}

// ── Section Header ────────────────────────────────────────────────────────────

class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAll;

  const SectionHeader({super.key, required this.title, this.onSeeAll});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.t1),
              ),
            ),
            if (onSeeAll != null)
              GestureDetector(
                onTap: onSeeAll,
                child: const Text(
                  'See all',
                  style: TextStyle(fontSize: 12, color: AppTheme.t3),
                ),
              ),
          ],
        ),
      );
}

// ── Genre Chip ────────────────────────────────────────────────────────────────

class GenreChip extends StatelessWidget {
  final String genre;
  final Color color;
  final VoidCallback onTap;

  const GenreChip({
    super.key,
    required this.genre,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color, color.withOpacity(0.5)],
            ),
          ),
          alignment: Alignment.bottomLeft,
          padding: const EdgeInsets.all(12),
          child: Text(
            genre,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                shadows: [Shadow(blurRadius: 4, color: Colors.black54)]),
          ),
        ),
      );
}

// ── Shimmer Loading ───────────────────────────────────────────────────────────

class ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerBox(
      {super.key, required this.width, required this.height, this.borderRadius = 8});

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _anim = Tween<double>(begin: -1, end: 2)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _ctrl.repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _anim,
        builder: (_, __) => Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(_anim.value - 1, 0),
              end: Alignment(_anim.value, 0),
              colors: const [
                AppTheme.bg2,
                AppTheme.bg4,
                AppTheme.bg2,
              ],
            ),
          ),
        ),
      );
}
