/// A single track: a 30-second iTunes preview, a full-length free
/// (Jamendo / Internet Archive) song, or a full local file.
class Song {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String artworkUrl;
  final String audioUrl;
  final int durationMs;
  final bool isLocal;
  final bool isPreview;

  /// Where the track comes from: 'itunes', 'jamendo', 'archive', 'local'.
  /// Older saved songs have no source — it is inferred from the flags.
  final String source;

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.artworkUrl,
    required this.audioUrl,
    required this.durationMs,
    this.isLocal = false,
    this.isPreview = false,
    String? source,
  }) : source = source ?? (isLocal ? 'local' : 'itunes');

  /// Full-length track: local files and free licensed streams.
  bool get isFullSong => isLocal || source == 'jamendo' || source == 'archive';

  /// Short Arabic label shown next to the artist name.
  String get sourceLabel {
    if (isLocal) return 'من موبايلك';
    if (isPreview) return 'معاينة 30 ثانية';
    return 'أغنية كاملة';
  }

  /// Songs are identified by source + id so the same numeric id from
  /// iTunes and Jamendo never collide in favorites/playlists.
  String get key => '$source:$id';

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'artworkUrl': artworkUrl,
        'audioUrl': audioUrl,
        'durationMs': durationMs,
        'isLocal': isLocal,
        'isPreview': isPreview,
        'source': source,
      };

  factory Song.fromJson(Map<String, dynamic> json) => Song(
        id: json['id'].toString(),
        title: json['title'] as String? ?? 'بدون عنوان',
        artist: json['artist'] as String? ?? 'فنان غير معروف',
        album: json['album'] as String? ?? '',
        artworkUrl: json['artworkUrl'] as String? ?? '',
        audioUrl: json['audioUrl'] as String? ?? '',
        durationMs: json['durationMs'] as int? ?? 0,
        isLocal: json['isLocal'] as bool? ?? false,
        isPreview: json['isPreview'] as bool? ?? false,
        source: json['source'] as String?,
      );

  /// Build a Song from one iTunes Search API result entry.
  factory Song.fromItunes(Map<String, dynamic> json) {
    final artwork = (json['artworkUrl100'] as String? ?? '')
        .replaceAll('100x100bb.jpg', '600x600bb.jpg');
    return Song(
      id: (json['trackId'] ?? json['collectionId'] ?? '').toString(),
      title: json['trackName'] as String? ?? 'بدون عنوان',
      artist: json['artistName'] as String? ?? 'فنان غير معروف',
      album: json['collectionName'] as String? ?? '',
      artworkUrl: artwork,
      audioUrl: json['previewUrl'] as String? ?? '',
      durationMs: json['trackTimeMillis'] as int? ?? 30000,
      isLocal: false,
      isPreview: true,
      source: 'itunes',
    );
  }

  /// Build a Song from one Jamendo API track entry.
  /// Jamendo `audio` is a full-length MP3 stream (Creative Commons).
  /// Jamendo `duration` is in seconds.
  factory Song.fromJamendo(Map<String, dynamic> json) {
    final durationSec = json['duration'] is num
        ? (json['duration'] as num).toInt()
        : int.tryParse(json['duration']?.toString() ?? '') ?? 0;
    return Song(
      id: (json['id'] ?? '').toString(),
      title: json['name'] as String? ?? 'بدون عنوان',
      artist: json['artist_name'] as String? ?? 'فنان غير معروف',
      album: json['album_name'] as String? ?? '',
      artworkUrl: json['album_image'] as String? ?? '',
      audioUrl: json['audio'] as String? ?? '',
      durationMs: durationSec * 1000,
      isLocal: false,
      isPreview: false,
      source: 'jamendo',
    );
  }

  /// Build a Song from one Internet Archive item (free licensed music).
  factory Song.fromArchive({
    required String identifier,
    required String title,
    required String artist,
    required String audioFileName,
    required int durationSeconds,
  }) =>
      Song(
        id: identifier,
        title: title,
        artist: artist,
        album: '',
        artworkUrl: 'https://archive.org/services/img/$identifier',
        audioUrl:
            'https://archive.org/download/$identifier/${Uri.encodeComponent(audioFileName)}',
        durationMs: durationSeconds * 1000,
        isLocal: false,
        isPreview: false,
        source: 'archive',
      );

  String get durationLabel {
    final total = durationMs ~/ 1000;
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  bool operator ==(Object other) => other is Song && other.key == key;

  @override
  int get hashCode => key.hashCode;
}
