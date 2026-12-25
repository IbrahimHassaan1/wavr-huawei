import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../services/api_service.dart';
import '../services/download_service.dart';
import '../models/track.dart';
import '../theme/app_theme.dart';
import '../widgets/track_widgets.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;

  List<Track> _results = [];
  bool _loading = false;
  String _lastQuery = '';
  String? _urlDetected;
  bool _isUrl = false;

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    _checkIfUrl(q);
    if (q.isEmpty) {
      setState(() {
        _results = [];
        _loading = false;
        _urlDetected = null;
        _isUrl = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () => _search(q));
  }

  void _checkIfUrl(String q) {
    final dl = context.read<DownloadService>();
    if (dl.isSupportedUrl(q.trim())) {
      setState(() {
        _isUrl = true;
        _urlDetected = dl.isYouTubeUrl(q.trim()) ? 'YouTube' : 'Spotify';
      });
    } else {
      setState(() {
        _isUrl = false;
        _urlDetected = null;
      });
    }
  }

  Future<void> _search(String q) async {
    if (q == _lastQuery) return;
    _lastQuery = q;
    setState(() => _loading = true);
    final results = await context.read<ApiService>().searchJamendo(q);
    if (mounted && _lastQuery == q) {
      setState(() {
        _results = results;
        _loading = false;
      });
    }
  }

  Future<void> _downloadUrl() async {
    final url = _ctrl.text.trim();
    final dl = context.read<DownloadService>();

    if (!dl.backendAvailable) {
      _showBackendNotice();
      return;
    }

    final task = await dl.startDownload(url);
    if (task == null) return;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Download started! Check Downloads tab.'),
          backgroundColor: AppTheme.bg3,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          action: SnackBarAction(
            label: 'OK',
            textColor: AppTheme.crimson,
            onPressed: () {},
          ),
        ),
      );
      _ctrl.clear();
      setState(() {
        _isUrl = false;
        _urlDetected = null;
      });
    }
  }

  void _showBackendNotice() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bg2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Backend Not Connected',
            style: TextStyle(color: AppTheme.t1, fontWeight: FontWeight.w700)),
        content: const Text(
          'To download from YouTube or Spotify, you need to run the Wavr backend server.\n\n'
          '1. Install Python 3.10+\n'
          '2. pip install -r requirements.txt\n'
          '3. python server.py\n\n'
          'Then set the server URL in Settings.',
          style: TextStyle(color: AppTheme.t2, fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it', style: TextStyle(color: AppTheme.crimson)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 16, 16, 16),
            color: AppTheme.bg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Search',
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.t1)),
                const SizedBox(height: 14),
                // Search input
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.bg2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _focus.hasFocus
                          ? AppTheme.crimson.withOpacity(0.5)
                          : AppTheme.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(left: 14),
                        child: Icon(Icons.search, color: AppTheme.t3, size: 20),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _ctrl,
                          focusNode: _focus,
                          onChanged: _onChanged,
                          onSubmitted: _isUrl ? (_) => _downloadUrl() : null,
                          style: const TextStyle(
                              fontSize: 15, color: AppTheme.t1),
                          decoration: const InputDecoration(
                            hintText:
                                'Search or paste YouTube/Spotify link...',
                            hintStyle:
                                TextStyle(fontSize: 14, color: AppTheme.t3),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 14),
                          ),
                        ),
                      ),
                      if (_ctrl.text.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _ctrl.clear();
                            _onChanged('');
                          },
                          child: const Padding(
                            padding: EdgeInsets.only(right: 12),
                            child: Icon(Icons.close,
                                color: AppTheme.t3, size: 18),
                          ),
                        ),
                    ],
                  ),
                ),

                // URL detected banner
                if (_isUrl) ...[
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: _downloadUrl,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.crimsonSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppTheme.crimson.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.download_for_offline,
                              color: AppTheme.crimson, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$_urlDetected link detected!',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.crimson),
                                ),
                                const Text(
                                  'Tap to download as MP3',
                                  style: TextStyle(
                                      fontSize: 11, color: AppTheme.t3),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios,
                              size: 14, color: AppTheme.crimson),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Results
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.crimson, strokeWidth: 2))
                : _results.isEmpty && _lastQuery.isNotEmpty && !_isUrl
                    ? _EmptyState(query: _lastQuery)
                    : _results.isEmpty && _lastQuery.isEmpty
                        ? _StartState()
                        : ListView.builder(
                            itemCount: _results.length,
                            padding: const EdgeInsets.only(bottom: 80),
                            itemBuilder: (ctx, i) => TrackRow(
                              track: _results[i],
                              queue: _results,
                              index: i,
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _StartState extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.crimsonSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.search, color: AppTheme.crimson, size: 36),
            ),
            const SizedBox(height: 16),
            const Text('Search for music',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.t1)),
            const SizedBox(height: 6),
            const Text(
              'Or paste a YouTube / Spotify link to download',
              style: TextStyle(fontSize: 13, color: AppTheme.t3),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
}

class _EmptyState extends StatelessWidget {
  final String query;
  const _EmptyState({required this.query});
  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.music_off, color: AppTheme.t4, size: 48),
            const SizedBox(height: 12),
            Text('No results for "$query"',
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.t2)),
            const SizedBox(height: 4),
            const Text('Try a different search',
                style: TextStyle(fontSize: 13, color: AppTheme.t3)),
          ],
        ),
      );
}
