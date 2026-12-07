import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

import '../models/song.dart';

/// Scans the phone for local audio files (MP3 etc.) and plays them
/// full-length — no streaming, no subscription.
///
/// Uses a direct filesystem scan (dart:io) instead of a media-store
/// plugin, so the app builds with modern Android Gradle Plugin versions.
class LocalMusicService {
  /// Audio file extensions we look for.
  static const _audioExtensions = {
    '.mp3',
    '.m4a',
    '.wav',
    '.flac',
    '.ogg',
  };

  /// Folders scanned on the device. Overridable (tests point it at a
  /// temp folder instead of the phone's storage).
  final List<String> scanRoots;

  /// Folders scanned shallowly (files directly inside only) — the
  /// external storage root itself, when readable.
  final List<String> shallowRoots;

  LocalMusicService({List<String>? scanRoots, List<String>? shallowRoots})
      : scanRoots = scanRoots ??
            const [
              '/storage/emulated/0/Music',
              '/storage/emulated/0/Download',
            ],
        shallowRoots =
            shallowRoots ?? const ['/storage/emulated/0'];

  /// Asks for the audio permission (Android 13+: audio, older: storage).
  /// Returns true when the app is allowed to read local audio.
  Future<bool> ensurePermission() async {
    final audio = await Permission.audio.request();
    if (audio.isGranted) return true;
    final storage = await Permission.storage.request();
    return storage.isGranted;
  }

  /// Split a file name (without extension) into artist/title.
  /// "Artist - Title.mp3" -> artist "Artist", title "Title".
  /// Anything else -> artist "فنان غير معروف", title = the file name.
  static ({String artist, String title}) parseFileName(String fileName) {
    final base = fileName.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '').trim();
    final dash = base.indexOf(' - ');
    if (dash > 0 && dash < base.length - 3) {
      return (
        artist: base.substring(0, dash).trim(),
        title: base.substring(dash + 3).trim(),
      );
    }
    return (artist: 'فنان غير معروف', title: base);
  }

  /// Build a [Song] from one audio file on disk.
  static Song songFromFile(File file) {
    final name = file.uri.pathSegments.last;
    final parsed = parseFileName(name);
    return Song(
      id: file.path,
      title: parsed.title,
      artist: parsed.artist,
      album: '',
      artworkUrl: '',
      audioUrl: file.path,
      durationMs: 0,
      isLocal: true,
      isPreview: false,
    );
  }

  /// All songs found on the device, sorted by title.
  Future<List<Song>> loadLocalSongs() async {
    final songs = <Song>[];
    final seen = <String>{};

    void addFile(File file) {
      final path = file.path;
      if (seen.contains(path)) return;
      final lower = path.toLowerCase();
      if (!_audioExtensions.any(lower.endsWith)) return;
      seen.add(path);
      songs.add(songFromFile(file));
    }

    for (final root in scanRoots) {
      final dir = Directory(root);
      if (!await dir.exists()) continue;
      await for (final entity
          in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) addFile(entity);
        if (songs.length >= 2000) break;
      }
      if (songs.length >= 2000) break;
    }

    // Shallow scan of the storage root itself (files sitting directly
    // in it, not the whole tree — that would be far too slow).
    for (final root in shallowRoots) {
      final dir = Directory(root);
      if (!await dir.exists()) continue;
      await for (final entity in dir.list(recursive: false)) {
        if (entity is File) addFile(entity);
        if (songs.length >= 2000) break;
      }
      if (songs.length >= 2000) break;
    }

    songs.sort((a, b) => a.title.compareTo(b.title));
    return songs;
  }
}
