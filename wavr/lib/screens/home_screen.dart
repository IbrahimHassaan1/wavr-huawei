import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/player_service.dart';
import '../models/track.dart';
import '../theme/app_theme.dart';
import '../widgets/track_widgets.dart';
import 'genre_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ApiService _api;
  List<Track> _featured = [];
  List<Track> _newReleases = [];
  bool _loading = true;

  static const _genres = [
    ('Electronic', Color(0xFF6C3BCE)),
    ('Pop', Color(0xFFCC1122)),
    ('Hip Hop', Color(0xFFD4780A)),
    ('Jazz', Color(0xFF0A6BA8)),
    ('Rock', Color(0xFF1E3A1E)),
    ('Classical', Color(0xFF7B3F1A)),
    ('Ambient', Color(0xFF1C4A5A)),
    ('Funk', Color(0xFF5A2D5A)),
  ];

  @override
  void initState() {
    super.initState();
    _api = context.read<ApiService>();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      _api.fetchFeatured(limit: 12),
      _api.fetchNewReleases(limit: 12),
    ]);
    if (mounted) {
      setState(() {
        _featured = results[0];
        _newReleases = results[1];
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final recent = player.recent;
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good Morning' : hour < 17 ? 'Good Afternoon' : 'Good Evening';

    return RefreshIndicator(
      color: AppTheme.crimson,
      backgroundColor: AppTheme.bg2,
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [
          // Header
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                  16, MediaQuery.of(context).padding.top + 20, 16, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1A0508), AppTheme.bg],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(greeting,
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.t3,
                                    fontWeight: FontWeight.w500)),
                            const SizedBox(height: 2),
                            const Text(
                              'Wavr',
                              style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.t1,
                                  letterSpacing: -1),
                            ),
                          ],
                        ),
                      ),
                      // Logo accent
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.crimsonSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppTheme.crimson.withOpacity(0.3)),
                        ),
                        child: const Icon(Icons.graphic_eq,
                            color: AppTheme.crimson, size: 24),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Recently played quick grid
          if (recent.isNotEmpty) ...[
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 3.2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: recent.take(6).length,
                  itemBuilder: (ctx, i) {
                    final t = recent[i];
                    return GestureDetector(
                      onTap: () =>
                          player.playTrack(t, queue: recent.toList(), index: i),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.bg2,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        clipBehavior: Clip.hardEdge,
                        child: Row(
                          children: [
                            AspectRatio(
                              aspectRatio: 1,
                              child: t.imageUrl != null
                                  ? Image.network(t.imageUrl!,
                                      fit: BoxFit.cover)
                                  : Container(
                                      color: AppTheme.crimsonSoft,
                                      alignment: Alignment.center,
                                      child: Text(
                                          t.name.isNotEmpty ? t.name[0] : '?',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.crimson,
                                              fontSize: 16))),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10),
                                child: Text(
                                  t.name,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.t1),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],

          // Featured
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
          SliverToBoxAdapter(
            child: SectionHeader(
              title: '🔥 Featured',
              onSeeAll: () {},
            ),
          ),
          SliverToBoxAdapter(
            child: _loading
                ? _CardShimmerRow()
                : SizedBox(
                    height: 190,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _featured.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 14),
                      itemBuilder: (ctx, i) => TrackCard(
                        track: _featured[i],
                        queue: _featured,
                        index: i,
                      ),
                    ),
                  ),
          ),

          // Genres
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
          const SliverToBoxAdapter(
            child: SectionHeader(title: '🎛️ Browse Genres'),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 2.8,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: _genres.length,
                itemBuilder: (ctx, i) {
                  final (name, color) = _genres[i];
                  return GenreChip(
                    genre: name,
                    color: color,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => GenreScreen(genre: name.toLowerCase()))),
                  );
                },
              ),
            ),
          ),

          // New Releases
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
          SliverToBoxAdapter(
            child: SectionHeader(
              title: '✨ New Releases',
              onSeeAll: () {},
            ),
          ),
          SliverToBoxAdapter(
            child: _loading
                ? _CardShimmerRow()
                : SizedBox(
                    height: 190,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _newReleases.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 14),
                      itemBuilder: (ctx, i) => TrackCard(
                        track: _newReleases[i],
                        queue: _newReleases,
                        index: i,
                      ),
                    ),
                  ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}

class _CardShimmerRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 190,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: 5,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (_, __) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 148, height: 148, borderRadius: 12),
              const SizedBox(height: 8),
              ShimmerBox(width: 120, height: 12),
              const SizedBox(height: 4),
              ShimmerBox(width: 80, height: 10),
            ],
          ),
        ),
      );
}
