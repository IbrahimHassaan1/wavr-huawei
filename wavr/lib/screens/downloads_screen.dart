import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/download_service.dart';
import '../services/player_service.dart';
import '../models/track.dart';
import '../theme/app_theme.dart';
import '../widgets/track_widgets.dart';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});
  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    Future.microtask(
        () => context.read<DownloadService>().refreshDownloads());
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dl = context.watch<DownloadService>();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Downloads',
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.t1),
                      ),
                    ),
                    // Backend status dot
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: dl.backendAvailable
                            ? const Color(0xFF0F2E1A)
                            : const Color(0xFF2E0F0F),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: dl.backendAvailable
                              ? const Color(0xFF1DB954).withOpacity(0.4)
                              : AppTheme.crimson.withOpacity(0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: dl.backendAvailable
                                  ? const Color(0xFF1DB954)
                                  : AppTheme.crimson,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            dl.backendAvailable ? 'Online' : 'Offline',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: dl.backendAvailable
                                  ? const Color(0xFF1DB954)
                                  : AppTheme.crimson,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => context
                          .read<DownloadService>()
                          .refreshBackendCheck(),
                      child: const Icon(Icons.refresh,
                          color: AppTheme.t3, size: 20),
                    ),
                  ],
                ),
                if (!dl.backendAvailable) ...[
                  const SizedBox(height: 10),
                  _BackendOfflineBanner(),
                ],
              ],
            ),
          ),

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
                tabs: [
                  Tab(
                      text:
                          'Queue (${dl.tasks.where((t) => t.status != DownloadStatus.done).length})'),
                  Tab(
                      text:
                          'Saved (${dl.downloadedTracks.length})'),
                ],
              ),
            ),
          ),

          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _QueueTab(),
                _SavedTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BackendOfflineBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.crimsonSoft,
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: AppTheme.crimson.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline,
                color: AppTheme.crimson, size: 18),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Start the Wavr backend server to enable downloads',
                style: TextStyle(fontSize: 12, color: AppTheme.t2),
              ),
            ),
            GestureDetector(
              onTap: () => _showSetupDialog(context),
              child: const Text('Setup',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.crimson)),
            ),
          ],
        ),
      );

  void _showSetupDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bg2,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Server Setup',
            style: TextStyle(
                color: AppTheme.t1, fontWeight: FontWeight.w700)),
        content: const SingleChildScrollView(
          child: Text(
            'To enable YouTube/Spotify downloads:\n\n'
            '1. Install Python 3.10+\n'
            '2. cd wavr-backend\n'
            '3. pip install -r requirements.txt\n'
            '4. python server.py\n\n'
            'The server starts on port 8000.\n'
            'Make sure your phone is on the same network as the server.\n'
            'Enter the server IP in Settings > Backend URL.',
            style: TextStyle(
                color: AppTheme.t2, fontSize: 13, height: 1.6),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                const Text('OK', style: TextStyle(color: AppTheme.crimson)),
          ),
        ],
      ),
    );
  }
}

// ── Queue Tab ─────────────────────────────────────────────────────────────────

class _QueueTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final dl = context.watch<DownloadService>();
    final tasks =
        dl.tasks.where((t) => t.status != DownloadStatus.done).toList();

    if (tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.crimsonSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.download,
                  color: AppTheme.crimson, size: 34),
            ),
            const SizedBox(height: 16),
            const Text('No active downloads',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.t1)),
            const SizedBox(height: 6),
            const Text(
              'Paste a YouTube or Spotify link in Search',
              style: TextStyle(fontSize: 13, color: AppTheme.t3),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      itemCount: tasks.length,
      itemBuilder: (ctx, i) => _TaskTile(task: tasks[i]),
    );
  }
}

class _TaskTile extends StatelessWidget {
  final DownloadTask task;
  const _TaskTile({required this.task});

  @override
  Widget build(BuildContext context) {
    final isError = task.status == DownloadStatus.failed;
    final isActive = task.status == DownloadStatus.downloading ||
        task.status == DownloadStatus.processing;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.bg2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isError
                ? AppTheme.crimson.withOpacity(0.3)
                : AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  task.title,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.t1),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isError)
                GestureDetector(
                  onTap: () =>
                      context.read<DownloadService>().retryTask(task),
                  child: const Icon(Icons.refresh,
                      color: AppTheme.crimson, size: 20),
                )
              else
                GestureDetector(
                  onTap: () =>
                      context.read<DownloadService>().removeTask(task.id),
                  child: const Icon(Icons.close,
                      color: AppTheme.t3, size: 18),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                _statusLabel(task.status),
                style: TextStyle(
                    fontSize: 11,
                    color: isError ? AppTheme.crimson : AppTheme.t3),
              ),
              const Spacer(),
              if (isActive)
                Text(
                  '${(task.progress * 100).toInt()}%',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.crimson),
                ),
            ],
          ),
          if (isActive || task.status == DownloadStatus.queued) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: isActive ? task.progress : null,
                backgroundColor: AppTheme.bg4,
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.crimson),
                minHeight: 3,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _statusLabel(DownloadStatus s) {
    return switch (s) {
      DownloadStatus.queued => 'Waiting...',
      DownloadStatus.downloading => 'Downloading...',
      DownloadStatus.processing => 'Processing audio...',
      DownloadStatus.done => 'Complete',
      DownloadStatus.failed => 'Failed — tap ↻ to retry',
    };
  }
}

// ── Saved Tab ─────────────────────────────────────────────────────────────────

class _SavedTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final dl = context.watch<DownloadService>();
    final tracks = dl.downloadedTracks;

    if (tracks.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.music_note, color: AppTheme.t4, size: 48),
            SizedBox(height: 12),
            Text('No downloaded tracks',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.t2)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: tracks.length,
      itemBuilder: (ctx, i) => TrackRow(
        track: tracks[i],
        queue: tracks,
        index: i,
        onMoreTap: () => _showDeleteSheet(ctx, tracks[i]),
      ),
    );
  }

  void _showDeleteSheet(BuildContext context, Track track) {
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
            Text(track.name,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.t1)),
            const SizedBox(height: 16),
            ListTile(
              leading:
                  const Icon(Icons.delete_outline, color: AppTheme.crimson),
              title: const Text('Delete from device',
                  style: TextStyle(color: AppTheme.crimson)),
              onTap: () {
                Navigator.pop(context);
                context.read<DownloadService>().deleteDownload(track);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.close, color: AppTheme.t3),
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
