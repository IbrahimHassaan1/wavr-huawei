import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/track.dart';
import '../utils/extensions.dart';
import 'api_service.dart';

class DownloadService extends ChangeNotifier {
  final ApiService _api;
  final List<DownloadTask> _tasks = [];
  List<Track> _downloadedTracks = [];
  bool _backendAvailable = false;

  List<DownloadTask> get tasks => List.unmodifiable(_tasks);
  List<Track> get downloadedTracks => List.unmodifiable(_downloadedTracks);
  bool get backendAvailable => _backendAvailable;

  DownloadService(this._api) {
    _checkBackend();
  }

  Future<void> _checkBackend() async {
    _backendAvailable = await _api.checkBackendHealth();
    if (_backendAvailable) {
      await refreshDownloads();
    }
    notifyListeners();
  }

  Future<void> refreshBackendCheck() async {
    await _checkBackend();
  }

  Future<void> refreshDownloads() async {
    try {
      _downloadedTracks = await _api.getDownloadedTracks();
      notifyListeners();
    } catch (_) {}
  }

  bool isYouTubeUrl(String url) {
    return url.contains('youtube.com') || url.contains('youtu.be');
  }

  bool isSpotifyUrl(String url) {
    return url.contains('spotify.com');
  }

  bool isSupportedUrl(String url) {
    return isYouTubeUrl(url) || isSpotifyUrl(url);
  }

  Future<Map<String, dynamic>?> getUrlInfo(String url) async {
    if (!_backendAvailable) return null;
    try {
      return await _api.getUrlInfo(url);
    } catch (e) {
      return null;
    }
  }

  Future<DownloadTask?> startDownload(String url, {String? title}) async {
    if (!_backendAvailable) {
      return null;
    }
    if (!isSupportedUrl(url)) return null;

    final taskId = DateTime.now().millisecondsSinceEpoch.toString();
    final task = DownloadTask(
      id: taskId,
      url: url,
      title: title ?? _extractTitle(url),
      status: DownloadStatus.queued,
    );
    _tasks.insert(0, task);
    notifyListeners();

    _executeDownload(task);
    return task;
  }

  Future<void> _executeDownload(DownloadTask task) async {
    task.status = DownloadStatus.downloading;
    notifyListeners();

    try {
      final result = await _api.downloadUrl(
        task.url,
        onProgress: (p) {
          task.progress = p * 0.8; // 0-80% for download
          notifyListeners();
        },
      );

      task.status = DownloadStatus.processing;
      task.progress = 0.9;
      notifyListeners();

      task.resultTrack = Track.fromDownloadResult(result);
      task.status = DownloadStatus.done;
      task.progress = 1.0;

      await refreshDownloads();
      notifyListeners();
    } catch (e) {
      task.status = DownloadStatus.failed;
      task.error = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteDownload(Track track) async {
    await _api.deleteDownload(track.id);
    _downloadedTracks.removeWhere((t) => t.id == track.id);
    notifyListeners();
  }

  void removeTask(String taskId) {
    _tasks.removeWhere((t) => t.id == taskId);
    notifyListeners();
  }

  void retryTask(DownloadTask task) {
    task.status = DownloadStatus.queued;
    task.progress = 0;
    task.error = null;
    notifyListeners();
    _executeDownload(task);
  }

  String _extractTitle(String url) {
    if (isSpotifyUrl(url)) {
      final uri = Uri.tryParse(url);
      final parts = uri?.pathSegments ?? [];
      if (parts.length >= 2) {
        return '${parts[parts.length - 2].capitalize()} · Spotify';
      }
      return 'Spotify Track';
    }
    if (isYouTubeUrl(url)) {
      return 'YouTube Track';
    }
    return url;
  }

  int get activeDownloads =>
      _tasks.where((t) => t.status == DownloadStatus.downloading).length;

  int get completedDownloads =>
      _tasks.where((t) => t.status == DownloadStatus.done).length;
}


