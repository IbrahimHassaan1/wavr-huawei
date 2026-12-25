import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/track.dart';

class ApiService {
  static const String jamendoClientId = 'b6747d04';
  static const String jamendoBase = 'https://api.jamendo.com/v3.0';

  // Change this to your backend server IP/URL when deployed
  static const String _defaultBackendUrl = 'http://localhost:8000';

  late final Dio _dio;
  late final Dio _backendDio;
  String _backendUrl = _defaultBackendUrl;

  ApiService() {
    _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
    ));
    _backendDio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(minutes: 5),
    ));
    _loadBackendUrl();
  }

  Future<void> _loadBackendUrl() async {
    final prefs = await SharedPreferences.getInstance();
    _backendUrl = prefs.getString('backend_url') ?? _defaultBackendUrl;
    _backendDio.options.baseUrl = _backendUrl;
  }

  Future<void> setBackendUrl(String url) async {
    _backendUrl = url;
    _backendDio.options.baseUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('backend_url', url);
  }

  String get backendUrl => _backendUrl;

  // ── Jamendo API ──────────────────────────────────────────────────

  Future<List<Track>> fetchFeatured({int limit = 20, int offset = 0}) async {
    try {
      final res = await _dio.get('$jamendoBase/tracks', queryParameters: {
        'client_id': jamendoClientId,
        'format': 'json',
        'limit': limit,
        'offset': offset,
        'include': 'musicinfo',
        'audioformat': 'mp31',
        'order': 'popularity_week',
        'imagesize': 400,
      });
      final data = res.data as Map<String, dynamic>;
      final results = data['results'] as List? ?? [];
      return results
          .map((j) => Track.fromJamendo(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Track>> fetchByGenre(String tag, {int limit = 20}) async {
    try {
      final res = await _dio.get('$jamendoBase/tracks', queryParameters: {
        'client_id': jamendoClientId,
        'format': 'json',
        'limit': limit,
        'include': 'musicinfo',
        'audioformat': 'mp31',
        'tags': tag,
        'order': 'popularity_week',
        'imagesize': 400,
      });
      final data = res.data as Map<String, dynamic>;
      final results = data['results'] as List? ?? [];
      return results
          .map((j) => Track.fromJamendo(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Track>> searchJamendo(String query, {int limit = 30}) async {
    try {
      final res = await _dio.get('$jamendoBase/tracks', queryParameters: {
        'client_id': jamendoClientId,
        'format': 'json',
        'limit': limit,
        'include': 'musicinfo',
        'audioformat': 'mp31',
        'search': query,
        'imagesize': 400,
        'order': 'popularity_week',
      });
      final data = res.data as Map<String, dynamic>;
      final results = data['results'] as List? ?? [];
      return results
          .map((j) => Track.fromJamendo(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Track>> fetchNewReleases({int limit = 20}) async {
    try {
      final res = await _dio.get('$jamendoBase/tracks', queryParameters: {
        'client_id': jamendoClientId,
        'format': 'json',
        'limit': limit,
        'audioformat': 'mp31',
        'order': 'releasedate_desc',
        'imagesize': 400,
      });
      final data = res.data as Map<String, dynamic>;
      final results = data['results'] as List? ?? [];
      return results
          .map((j) => Track.fromJamendo(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Track>> fetchArtistTracks(String artistName,
      {int limit = 20}) async {
    try {
      final res = await _dio.get('$jamendoBase/tracks', queryParameters: {
        'client_id': jamendoClientId,
        'format': 'json',
        'limit': limit,
        'audioformat': 'mp31',
        'artist_name': artistName,
        'imagesize': 400,
      });
      final data = res.data as Map<String, dynamic>;
      final results = data['results'] as List? ?? [];
      return results
          .map((j) => Track.fromJamendo(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // ── Backend API (YouTube/Spotify) ────────────────────────────────

  Future<bool> checkBackendHealth() async {
    try {
      final res = await _backendDio.get('/health',
          options: Options(
              sendTimeout: const Duration(seconds: 5),
              receiveTimeout: const Duration(seconds: 5)));
      return res.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Download YouTube or Spotify track/playlist
  Future<Map<String, dynamic>> downloadUrl(
    String url, {
    required Function(double) onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final res = await _backendDio.post(
        '/download',
        data: {'url': url},
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          if (total > 0) onProgress(received / total);
        },
      );
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException(
          e.response?.data?['detail'] ?? 'Download failed: ${e.message}');
    }
  }

  /// Get info about a YouTube/Spotify URL without downloading
  Future<Map<String, dynamic>> getUrlInfo(String url) async {
    try {
      final res =
          await _backendDio.post('/info', data: {'url': url});
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException(
          e.response?.data?['detail'] ?? 'Failed to fetch info');
    }
  }

  /// List all downloaded tracks stored on backend
  Future<List<Track>> getDownloadedTracks() async {
    try {
      final res = await _backendDio.get('/downloads');
      final data = res.data as List? ?? [];
      return data
          .map((j) => Track.fromDownloadResult(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Delete a downloaded track from backend
  Future<bool> deleteDownload(String trackId) async {
    try {
      await _backendDio.delete('/downloads/$trackId');
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Stream URL for a backend-hosted track
  String streamUrl(String trackId) => '$_backendUrl/stream/$trackId';

  // ── Batch download for playlists ─────────────────────────────────

  Future<List<Map<String, dynamic>>> downloadPlaylist(
    String url, {
    required Function(int done, int total, String currentTitle) onProgress,
  }) async {
    try {
      final res =
          await _backendDio.post('/download/playlist', data: {'url': url},
              options: Options(receiveTimeout: const Duration(minutes: 30)));
      final data = res.data as Map<String, dynamic>;
      final tracks = data['tracks'] as List? ?? [];
      return tracks.cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw ApiException(e.response?.data?['detail'] ?? 'Playlist download failed');
    }
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}
