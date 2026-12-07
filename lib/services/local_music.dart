import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/song.dart';

/// Scans the phone for local audio files (MP3 etc.) and plays them
/// full-length — no streaming, no subscription.
class LocalMusicService {
  final OnAudioQuery _audioQuery;

  LocalMusicService({OnAudioQuery? audioQuery})
      : _audioQuery = audioQuery ?? OnAudioQuery();

  /// Asks for the audio permission (Android 13+: audio, older: storage).
  /// Returns true when the app is allowed to read local audio.
  Future<bool> ensurePermission() async {
    final audio = await Permission.audio.request();
    if (audio.isGranted) return true;
    final storage = await Permission.storage.request();
    return storage.isGranted;
  }

  /// All songs found on the device, sorted by title.
  Future<List<Song>> loadLocalSongs() async {
    final songs = await _audioQuery.querySongs(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );
    return songs
        .where((s) => s.uri != null && s.duration != null && s.duration! > 0)
        .map((s) => Song(
              id: s.id.toString(),
              title: s.title,
              artist: s.artist ?? 'فنان غير معروف',
              album: s.album ?? '',
              artworkUrl: '',
              audioUrl: s.uri!,
              durationMs: s.duration ?? 0,
              isLocal: true,
              isPreview: false,
            ))
        .toList();
  }
}
