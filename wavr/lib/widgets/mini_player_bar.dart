import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/player_service.dart';
import '../theme/app_theme.dart';
import '../screens/now_playing_screen.dart';

class MiniPlayerBar extends StatelessWidget {
  const MiniPlayerBar({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    if (player.current == null) return const SizedBox.shrink();

    final track = player.current!;

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (_, a1, a2) => const NowPlayingScreen(),
          transitionsBuilder: (_, anim, __, child) => SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
            child: child,
          ),
        ),
      ),
      child: Container(
        height: 70,
        decoration: const BoxDecoration(
          color: AppTheme.bg1,
          border: Border(top: BorderSide(color: AppTheme.border)),
        ),
        child: Column(
          children: [
            // Progress line
            AnimatedBuilder(
              animation: player,
              builder: (_, __) => LinearProgressIndicator(
                value: player.progress,
                backgroundColor: Colors.transparent,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppTheme.crimson),
                minHeight: 2,
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    // Art
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        width: 42,
                        height: 42,
                        child: track.imageUrl != null
                            ? CachedNetworkImage(
                                imageUrl: track.imageUrl!,
                                fit: BoxFit.cover,
                                placeholder: (_, __) =>
                                    Container(color: AppTheme.bg3),
                                errorWidget: (_, __, ___) =>
                                    Container(color: AppTheme.bg3),
                              )
                            : Container(
                                color: AppTheme.bg3,
                                alignment: Alignment.center,
                                child: Text(
                                  track.name.isNotEmpty ? track.name[0] : '?',
                                  style: const TextStyle(
                                      color: AppTheme.crimson,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 18),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Track info
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.name,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.t1),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            track.artist,
                            style: const TextStyle(
                                fontSize: 11, color: AppTheme.t3),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    // Controls
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _CtrlBtn(
                          icon: Icons.skip_previous,
                          onTap: () => player.previous(),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: player.togglePlay,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: const BoxDecoration(
                              color: AppTheme.crimson,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              player.isPlaying
                                  ? Icons.pause
                                  : Icons.play_arrow,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        _CtrlBtn(
                          icon: Icons.skip_next,
                          onTap: () => player.next(),
                        ),
                      ],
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

class _CtrlBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CtrlBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, color: AppTheme.t2, size: 22),
        ),
      );
}
