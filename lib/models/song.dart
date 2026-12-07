/// A single track, either a 30-second iTunes preview or a full local file.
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
  });

  /// iTunes preview songs are identified by their track id.
  String get key => isLocal ? 'local:$id' : 'itunes:$id';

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
    );
  }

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
