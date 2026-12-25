import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:math';
import '../models/track.dart';

enum RepeatMode { off, all, one }

class PlayerService extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();

  Track? _current;
  List<Track> _queue = [];
  int _queueIndex = 0;
  bool _shuffle = false;
  RepeatMode _repeat = RepeatMode.off;
  Set<String> _liked = {};
  List<Track> _recent = [];

  // Getters
  Track? get current => _current;
  List<Track> get queue => List.unmodifiable(_queue);
  int get queueIndex => _queueIndex;
  bool get shuffle => _shuffle;
  RepeatMode get repeat => _repeat;
  Set<String> get liked => _liked;
  List<Track> get recent => List.unmodifiable(_recent);
  AudioPlayer get player => _player;

  bool get isPlaying => _player.playing;
  Duration get position => _player.position;
  Duration? get duration => _player.duration;
  double get progress {
    final d = duration;
    if (d == null || d.inMilliseconds == 0) return 0;
    return position.inMilliseconds / d.inMilliseconds;
  }

  PlayerService() {
    _init();
  }

  Future<void> _init() async {
    await _loadPrefs();

    _player.playerStateStream.listen((state) {
      notifyListeners();
      if (state.processingState == ProcessingState.completed) {
        _onTrackComplete();
      }
    });

    _player.positionStream.listen((_) => notifyListeners());
    _player.durationStream.listen((_) => notifyListeners());
    _player.volumeStream.listen((_) => notifyListeners());
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final likedJson = prefs.getString('liked_tracks');
    if (likedJson != null) {
      _liked = Set<String>.from(json.decode(likedJson) as List);
    }
    final recentJson = prefs.getString('recent_tracks');
    if (recentJson != null) {
      final list = json.decode(recentJson) as List;
      _recent = list
          .map((j) => Track.fromJson(j as Map<String, dynamic>))
          .take(20)
          .toList();
    }
    _shuffle = prefs.getBool('shuffle') ?? false;
    _repeat = RepeatMode.values[prefs.getInt('repeat') ?? 0];
    notifyListeners();
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('liked_tracks', json.encode(_liked.toList()));
    await prefs.setString(
        'recent_tracks', json.encode(_recent.take(20).map((t) => t.toJson()).toList()));
    await prefs.setBool('shuffle', _shuffle);
    await prefs.setInt('repeat', _repeat.index);
  }

  // ── Playback ──────────────────────────────────────────────────────

  Future<void> playTrack(Track track, {List<Track>? queue, int? index}) async {
    if (queue != null) {
      _queue = List.from(queue);
      _queueIndex = index ?? 0;
    } else if (!_queue.contains(track)) {
      _queue = [track];
      _queueIndex = 0;
    } else {
      _queueIndex = _queue.indexOf(track);
    }

    _current = track;
    _addToRecent(track);
    notifyListeners();

    try {
      final audioSource = AudioSource.uri(
        Uri.parse(track.playableUrl),
        tag: MediaItem(
          id: track.id,
          title: track.name,
          artist: track.artist,
          album: track.album,
          artUri: track.imageUrl != null ? Uri.parse(track.imageUrl!) : null,
          duration: Duration(seconds: track.durationSeconds),
        ),
      );
      await _player.setAudioSource(audioSource);
      await _player.play();
    } catch (e) {
      debugPrint('PlayerService: playback error: $e');
    }
  }

  Future<void> togglePlay() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;
    int nextIdx;
    if (_shuffle) {
      nextIdx = _randomIndex();
    } else {
      nextIdx = _queueIndex + 1;
      if (nextIdx >= _queue.length) {
        if (_repeat == RepeatMode.all) {
          nextIdx = 0;
        } else {
          return;
        }
      }
    }
    await playTrack(_queue[nextIdx], index: nextIdx);
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    if (position.inSeconds > 3) {
      await _player.seek(Duration.zero);
      return;
    }
    int prevIdx = _queueIndex - 1;
    if (prevIdx < 0) prevIdx = _queue.length - 1;
    await playTrack(_queue[prevIdx], index: prevIdx);
  }

  Future<void> seekTo(double ratio) async {
    final d = duration;
    if (d == null) return;
    await _player.seek(Duration(milliseconds: (d.inMilliseconds * ratio).round()));
  }

  Future<void> setVolume(double volume) async {
    await _player.setVolume(volume.clamp(0.0, 1.0));
  }

  // ── Queue ─────────────────────────────────────────────────────────

  void addToQueue(Track track) {
    _queue.add(track);
    notifyListeners();
  }

  void removeFromQueue(int index) {
    if (index >= 0 && index < _queue.length) {
      _queue.removeAt(index);
      if (index < _queueIndex) _queueIndex--;
      notifyListeners();
    }
  }

  void reorderQueue(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex--;
    final track = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, track);
    notifyListeners();
  }

  // ── Toggles ──────────────────────────────────────────────────────

  void toggleShuffle() {
    _shuffle = !_shuffle;
    _savePrefs();
    notifyListeners();
  }

  void cycleRepeat() {
    _repeat = RepeatMode.values[(_repeat.index + 1) % RepeatMode.values.length];
    _savePrefs();
    notifyListeners();
  }

  void toggleLike(Track track) {
    if (_liked.contains(track.id)) {
      _liked.remove(track.id);
    } else {
      _liked.add(track.id);
    }
    _savePrefs();
    notifyListeners();
  }

  bool isLiked(String trackId) => _liked.contains(trackId);

  // ── Internal ─────────────────────────────────────────────────────

  void _addToRecent(Track track) {
    _recent.removeWhere((t) => t.id == track.id);
    _recent.insert(0, track);
    if (_recent.length > 20) _recent = _recent.take(20).toList();
    _savePrefs();
  }

  void _onTrackComplete() {
    if (_repeat == RepeatMode.one) {
      _player.seek(Duration.zero);
      _player.play();
    } else {
      next();
    }
  }

  final _rng = Random();

  int _randomIndex() {
    if (_queue.length <= 1) return 0;
    int idx;
    do {
      idx = _rng.nextInt(_queue.length);
    } while (idx == _queueIndex);
    return idx;
  }

  // ── Formatting ───────────────────────────────────────────────────

  String formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
