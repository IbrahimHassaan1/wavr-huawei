import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/track.dart';

class LibraryProvider extends ChangeNotifier {
  List<Playlist> _playlists = [];
  Set<String> _likedIds = {};

  List<Playlist> get playlists => List.unmodifiable(_playlists);

  Playlist? get likedPlaylist {
    try {
      return _playlists.firstWhere((p) => p.id == 'liked');
    } catch (_) {
      return null;
    }
  }

  List<Track> get likedTracks => likedPlaylist?.tracks ?? [];

  LibraryProvider() {
    _init();
  }

  Future<void> _init() async {
    await _load();
    if (_playlists.isEmpty) {
      _playlists = [
        Playlist(id: 'liked', name: 'Liked Songs', emoji: '❤️'),
        Playlist(id: 'chill', name: 'Chill Vibes', emoji: '🌊'),
        Playlist(id: 'focus', name: 'Deep Focus', emoji: '🎯'),
      ];
      await _save();
    }
    notifyListeners();
  }

  bool isLiked(String trackId) => _likedIds.contains(trackId);

  Future<void> toggleLike(Track track) async {
    final liked = _playlists.firstWhere(
      (p) => p.id == 'liked',
      orElse: () {
        final pl = Playlist(id: 'liked', name: 'Liked Songs', emoji: '❤️');
        _playlists.insert(0, pl);
        return pl;
      },
    );
    if (_likedIds.contains(track.id)) {
      _likedIds.remove(track.id);
      liked.tracks.removeWhere((t) => t.id == track.id);
    } else {
      _likedIds.add(track.id);
      if (!liked.tracks.any((t) => t.id == track.id)) {
        liked.tracks.insert(0, track);
      }
    }
    await _save();
    notifyListeners();
  }

  Future<void> createPlaylist(String name, {String? emoji}) async {
    final id = 'pl_${DateTime.now().millisecondsSinceEpoch}';
    _playlists.add(Playlist(id: id, name: name, emoji: emoji ?? '🎵'));
    await _save();
    notifyListeners();
  }

  Future<void> deletePlaylist(String id) async {
    _playlists.removeWhere((p) => p.id == id);
    await _save();
    notifyListeners();
  }

  Future<void> renamePlaylist(String id, String newName) async {
    final pl = _playlists.firstWhere((p) => p.id == id, orElse: () => _playlists.first);
    pl.name = newName;
    await _save();
    notifyListeners();
  }

  Future<void> addTrackToPlaylist(String playlistId, Track track) async {
    final pl = _playlists.firstWhere((p) => p.id == playlistId, orElse: () => _playlists.first);
    if (!pl.tracks.any((t) => t.id == track.id)) {
      pl.tracks.add(track);
      await _save();
      notifyListeners();
    }
  }

  Future<void> removeTrackFromPlaylist(String playlistId, String trackId) async {
    final pl = _playlists.firstWhere((p) => p.id == playlistId, orElse: () => _playlists.first);
    pl.tracks.removeWhere((t) => t.id == trackId);
    await _save();
    notifyListeners();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('library_playlists');
    if (data != null) {
      final list = json.decode(data) as List;
      _playlists = list
          .map((j) => Playlist.fromJson(j as Map<String, dynamic>))
          .toList();
      // rebuild liked set
      final liked = _playlists.firstWhere((p) => p.id == 'liked', orElse: () => Playlist(id: 'liked', name: 'Liked Songs'));
      _likedIds = liked.tracks.map((t) => t.id).toSet();
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'library_playlists',
        json.encode(_playlists.map((p) => p.toJson()).toList()));
  }
}
