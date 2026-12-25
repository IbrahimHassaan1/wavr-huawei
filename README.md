# Wavr 🎵

A full-featured music app for Android & iOS.  
Stream free music via Jamendo (Creative Commons) and download from YouTube & Spotify.

## Structure

```
wavr/          Flutter app
backend/       Python download server
```

## Flutter App — Quick Start

```bash
cd wavr
flutter pub get
flutter run
```

Requires Flutter 3.x with Dart 3.x.

## Features

- 🎵 Stream music from Jamendo (free, legal, no account needed)
- 🔍 Search by track name or artist
- 📥 Download from YouTube & Spotify (requires backend server)
- 📋 Playlists with create, rename, delete, swipe-to-remove
- ❤️ Like tracks, view recent plays
- 🎛️ Browse by genre
- 🔀 Shuffle, repeat (off/all/one)
- 📻 Background playback with lock-screen controls
- 💾 Offline downloads tab

## Backend Server

See `backend/README.md` for setup instructions.

## App — Architecture

```
lib/
  main.dart              App entry, shell, nav bar
  models/
    track.dart           Track, Playlist, DownloadTask
  services/
    player_service.dart  just_audio wrapper, queue, prefs
    api_service.dart     Jamendo + backend REST calls
    download_service.dart Download queue management
  providers/
    library_provider.dart Playlists + liked tracks (SharedPrefs)
  screens/
    home_screen.dart     Featured, genres, recent
    search_screen.dart   Search + URL paste-to-download
    library_screen.dart  Playlists / Liked / Recent tabs
    playlist_screen.dart Playlist detail, mosaic art, swipe-remove
    genre_screen.dart    Genre track list
    downloads_screen.dart Queue + saved tabs
    now_playing_screen.dart Full player
    settings_screen.dart Backend URL config
  widgets/
    track_widgets.dart   TrackRow, TrackCard, GenreChip, Shimmer…
    mini_player_bar.dart Persistent bottom player bar
  theme/
    app_theme.dart       Color palette + Material 3 dark theme
  utils/
    extensions.dart      String.capitalize()
```
