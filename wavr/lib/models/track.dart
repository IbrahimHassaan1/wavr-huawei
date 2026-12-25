import 'package:equatable/equatable.dart';

enum TrackSource { jamendo, youtube, spotify, local }

class Track extends Equatable {
  final String id;
  final String name;
  final String artist;
  final String? album;
  final String? imageUrl;
  final String? audioUrl;
  final String? localPath;
  final int durationSeconds;
  final TrackSource source;
  final Map<String, dynamic>? meta;

  const Track({
    required this.id,
    required this.name,
    required this.artist,
    this.album,
    this.imageUrl,
    this.audioUrl,
    this.localPath,
    this.durationSeconds = 0,
    this.source = TrackSource.jamendo,
    this.meta,
  });

  bool get isDownloaded => localPath != null;
  bool get isLocal => source == TrackSource.local;

  String get playableUrl => localPath ?? audioUrl ?? '';

  String get durationFormatted {
    final m = durationSeconds ~/ 60;
    final s = durationSeconds % 60;
    return '${m}:${s.toString().padLeft(2, '0')}';
  }

  Track copyWith({
    String? id,
    String? name,
    String? artist,
    String? album,
    String? imageUrl,
    String? audioUrl,
    String? localPath,
    int? durationSeconds,
    TrackSource? source,
    Map<String, dynamic>? meta,
  }) =>
      Track(
        id: id ?? this.id,
        name: name ?? this.name,
        artist: artist ?? this.artist,
        album: album ?? this.album,
        imageUrl: imageUrl ?? this.imageUrl,
        audioUrl: audioUrl ?? this.audioUrl,
        localPath: localPath ?? this.localPath,
        durationSeconds: durationSeconds ?? this.durationSeconds,
        source: source ?? this.source,
        meta: meta ?? this.meta,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'artist': artist,
        'album': album,
        'imageUrl': imageUrl,
        'audioUrl': audioUrl,
        'localPath': localPath,
        'durationSeconds': durationSeconds,
        'source': source.name,
        'meta': meta,
      };

  factory Track.fromJson(Map<String, dynamic> json) => Track(
        id: json['id'] ?? '',
        name: json['name'] ?? 'Unknown Track',
        artist: json['artist'] ?? 'Unknown Artist',
        album: json['album'],
        imageUrl: json['imageUrl'],
        audioUrl: json['audioUrl'],
        localPath: json['localPath'],
        durationSeconds: json['durationSeconds'] ?? 0,
        source: TrackSource.values.firstWhere(
          (s) => s.name == json['source'],
          orElse: () => TrackSource.jamendo,
        ),
        meta: json['meta'],
      );

  // From Jamendo API response
  factory Track.fromJamendo(Map<String, dynamic> json) => Track(
        id: 'jamendo_${json['id']}',
        name: json['name'] ?? '',
        artist: json['artist_name'] ?? '',
        album: json['album_name'],
        imageUrl: json['image'],
        audioUrl: json['audio'],
        durationSeconds: json['duration'] ?? 0,
        source: TrackSource.jamendo,
        meta: {'jamendoId': json['id'], 'license': json['license_ccurl']},
      );

  // From backend YouTube/Spotify download response
  factory Track.fromDownloadResult(Map<String, dynamic> json) => Track(
        id: json['id'] ?? 'dl_${DateTime.now().millisecondsSinceEpoch}',
        name: json['title'] ?? 'Unknown',
        artist: json['artist'] ?? 'Unknown',
        album: json['album'],
        imageUrl: json['thumbnail'],
        localPath: json['file_path'],
        durationSeconds: json['duration'] ?? 0,
        source: json['source'] == 'spotify'
            ? TrackSource.spotify
            : TrackSource.youtube,
        meta: json,
      );

  @override
  List<Object?> get props =>
      [id, name, artist, localPath, audioUrl, source];
}

class Playlist {
  final String id;
  String name;
  List<Track> tracks;
  String? emoji;
  DateTime createdAt;

  Playlist({
    required this.id,
    required this.name,
    List<Track>? tracks,
    this.emoji,
    DateTime? createdAt,
  })  : tracks = tracks ?? [],
        createdAt = createdAt ?? DateTime.now();

  Playlist copyWith({String? name, List<Track>? tracks, String? emoji}) =>
      Playlist(
        id: id,
        name: name ?? this.name,
        tracks: tracks ?? this.tracks,
        emoji: emoji ?? this.emoji,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'tracks': tracks.map((t) => t.toJson()).toList(),
        'emoji': emoji,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Playlist.fromJson(Map<String, dynamic> json) => Playlist(
        id: json['id'],
        name: json['name'],
        tracks: (json['tracks'] as List?)
                ?.map((t) => Track.fromJson(t as Map<String, dynamic>))
                .toList() ??
            [],
        emoji: json['emoji'],
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : DateTime.now(),
      );
}

class DownloadTask {
  final String id;
  final String url;
  final String title;
  final String? thumbnail;
  DownloadStatus status;
  double progress;
  String? error;
  Track? resultTrack;

  DownloadTask({
    required this.id,
    required this.url,
    required this.title,
    this.thumbnail,
    this.status = DownloadStatus.queued,
    this.progress = 0,
    this.error,
    this.resultTrack,
  });
}

enum DownloadStatus { queued, downloading, processing, done, failed }
