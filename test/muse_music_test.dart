import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:muse_music/models/song.dart';
import 'package:muse_music/services/archive_api.dart';
import 'package:muse_music/services/itunes_api.dart';
import 'package:muse_music/services/jamendo_api.dart';
import 'package:muse_music/services/library_store.dart';
import 'package:muse_music/services/local_music.dart';
import 'package:muse_music/services/queue_manager.dart';

Song sampleSong(String id, {String title = 'أغنية'}) => Song(
      id: id,
      title: title,
      artist: 'فنان',
      album: 'ألبوم',
      artworkUrl: '',
      audioUrl: 'https://example.com/$id.m4a',
      durationMs: 30000,
      isPreview: true,
    );

class MemoryStore implements KeyValueStore {
  final Map<String, String> data = {};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async {
    data[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    data.remove(key);
  }
}

void main() {
  group('iTunes parsing', () {
    test('parses search results and upgrades artwork to 600x600', () {
      const body = '''
      {
        "resultCount": 2,
        "results": [
          {"trackId": 1, "trackName": "تملي معاك", "artistName": "عمرو دياب",
           "collectionName": "تملي معاك", "artworkUrl100": "https://example.com/a/100x100bb.jpg",
           "previewUrl": "https://example.com/a.m4a", "trackTimeMillis": 30000},
          {"trackId": 2, "trackName": "بدون معاينة", "artistName": "فنان",
           "collectionName": "ألبوم", "artworkUrl100": "https://example.com/b/100x100bb.jpg",
           "trackTimeMillis": 30000}
        ]
      }''';
      final songs = ItunesApi.parseSearchResponse(body);
      // The entry without a previewUrl is dropped.
      expect(songs, hasLength(1));
      expect(songs.first.title, 'تملي معاك');
      expect(songs.first.artist, 'عمرو دياب');
      expect(songs.first.isPreview, isTrue);
      expect(songs.first.artworkUrl,
          'https://example.com/a/600x600bb.jpg');
    });

    test('empty results parse to an empty list', () {
      expect(ItunesApi.parseSearchResponse('{"resultCount":0,"results":[]}'),
          isEmpty);
    });
  });

  group('Song model', () {
    test('JSON round-trip keeps every field', () {
      final song = sampleSong('7', title: 'اختبار');
      final restored = Song.fromJson(song.toJson());
      expect(restored, equals(song));
      expect(restored.durationLabel, '0:30');
    });

    test('same key means same song', () {
      expect(sampleSong('1'), equals(sampleSong('1', title: 'عنوان آخر')));
    });
  });

  group('QueueManager', () {
    test('next/previous walk the queue and stop at the end', () {
      final q = QueueManager();
      final songs = [sampleSong('1'), sampleSong('2'), sampleSong('3')];
      q.setQueue(songs);
      expect(q.current, songs[0]);
      expect(q.next(), songs[1]);
      expect(q.next(), songs[2]);
      expect(q.next(), isNull); // end of queue, repeat off
      expect(q.previous(), songs[1]);
    });

    test('repeat-all wraps around at the end', () {
      final q = QueueManager();
      q.setQueue([sampleSong('1'), sampleSong('2')]);
      q.repeat = RepeatMode.all;
      q.next();
      expect(q.next(), sampleSong('1')); // wrapped to the start
      expect(q.previous(), sampleSong('2')); // wrapped to the end
    });

    test('repeat-one keeps the same song', () {
      final q = QueueManager();
      q.setQueue([sampleSong('1'), sampleSong('2')]);
      q.repeat = RepeatMode.one;
      expect(q.next(), sampleSong('1'));
      expect(q.previous(), sampleSong('1'));
    });

    test('shuffle picks a different track', () {
      final q = QueueManager();
      q.setQueue(
          [sampleSong('1'), sampleSong('2'), sampleSong('3'), sampleSong('4')]);
      q.shuffle = true;
      final first = q.current;
      final next = q.next();
      expect(next, isNotNull);
      expect(next, isNot(first));
    });
  });

  group('Jamendo parsing (full songs)', () {
    test('parses tracks to full-length songs', () {
      const body = '''
      {
        "headers": {"status": "success", "code": 0, "error_message": "", "warnings": "", "results_count": 2},
        "results": [
          {"id": 123, "name": "أغنية كاملة", "artist_name": "فنان حر",
           "album_name": "ألبوم حر", "album_image": "https://example.com/c.jpg",
           "audio": "https://example.com/c.mp3", "duration": 187},
          {"id": 124, "name": "بدون صوت", "artist_name": "فنان",
           "album_name": "", "album_image": "", "audio": "", "duration": 200}
        ]
      }''';
      final songs = JamendoApi.parseTracksResponse(body);
      // The entry without an audio URL is dropped.
      expect(songs, hasLength(1));
      expect(songs.first.title, 'أغنية كاملة');
      expect(songs.first.isPreview, isFalse);
      expect(songs.first.isFullSong, isTrue);
      expect(songs.first.source, 'jamendo');
      expect(songs.first.durationMs, 187000);
      expect(songs.first.durationLabel, '3:07');
      expect(songs.first.sourceLabel, 'أغنية كاملة');
    });

    test('a failed Jamendo response throws so the caller can fall back', () {
      const body = '''
      {
        "headers": {"status": "failed", "code": 5,
          "error_message": "Jamendo Api Invalid Client Id Error",
          "warnings": "", "results_count": 0},
        "results": []
      }''';
      expect(() => JamendoApi.parseTracksResponse(body), throwsException);
    });

    test('same numeric id from iTunes and Jamendo are different songs', () {
      final itunes = sampleSong('5');
      final jamendo = Song(
        id: '5',
        title: 'أغنية',
        artist: 'فنان',
        album: '',
        artworkUrl: '',
        audioUrl: 'https://example.com/5.mp3',
        durationMs: 180000,
        source: 'jamendo',
      );
      expect(itunes.key, isNot(jamendo.key));
      expect(itunes, isNot(jamendo));
      final restored = Song.fromJson(jamendo.toJson());
      expect(restored, equals(jamendo));
      expect(restored.source, 'jamendo');
    });
  });

  group('Internet Archive parsing (fallback full songs)', () {
    test('parses search docs and picks the MP3 from metadata', () {
      const searchBody = '''
      {"response": {"numFound": 1, "docs": [
        {"identifier": "test-item", "title": "ألبوم مجاني",
         "creator": "فنان حر"}
      ]}}''';
      final docs = ArchiveApi.parseSearchResponse(searchBody);
      expect(docs, hasLength(1));
      expect(docs.first['identifier'], 'test-item');

      const metaBody = '''
      {"files": [
        {"name": "test-item_cover.jpg", "format": "JPEG"},
        {"name": "song1.mp3", "format": "VBR MP3", "length": "245.5"}
      ]}''';
      final song = ArchiveApi.parseMetadata(
        identifier: 'test-item',
        title: 'ألبوم مجاني',
        artist: 'فنان حر',
        body: metaBody,
      );
      expect(song, isNotNull);
      expect(song!.audioUrl,
          'https://archive.org/download/test-item/song1.mp3');
      expect(song.durationMs, 245000);
      expect(song.isFullSong, isTrue);
      expect(song.source, 'archive');
    });

    test('metadata without an MP3 returns null', () {
      const metaBody = '''
      {"files": [{"name": "cover.jpg", "format": "JPEG"}]}''';
      expect(
          ArchiveApi.parseMetadata(
            identifier: 'x',
            title: 't',
            artist: 'a',
            body: metaBody,
          ),
          isNull);
    });
  });

  group('LibraryStore (favorites + playlists)', () {
    test('toggleFavorite adds and removes', () async {
      final store = LibraryStore(store: MemoryStore());
      await store.load();
      final song = sampleSong('1');
      await store.toggleFavorite(song);
      expect(store.isFavorite(song), isTrue);
      await store.toggleFavorite(song);
      expect(store.isFavorite(song), isFalse);
    });

    test('playlists: create, add, no duplicates, rename, delete', () async {
      final store = LibraryStore(store: MemoryStore());
      await store.load();
      expect(await store.createPlaylist('تسعيناتي'), isTrue);
      expect(await store.createPlaylist('تسعيناتي'), isFalse); // duplicate
      expect(await store.createPlaylist('  '), isFalse); // blank

      final song = sampleSong('1');
      expect(await store.addToPlaylist('تسعيناتي', song), isTrue);
      expect(await store.addToPlaylist('تسعيناتي', song), isFalse);
      expect(store.playlists['تسعيناتي'], hasLength(1));

      expect(await store.renamePlaylist('تسعيناتي', 'أغاني زمان'), isTrue);
      expect(store.playlists.containsKey('أغاني زمان'), isTrue);
      expect(store.playlists['أغاني زمان'], hasLength(1));

      await store.deletePlaylist('أغاني زمان');
      expect(store.playlists, isEmpty);
    });

    test('favorites survive a reload from storage', () async {
      final memory = MemoryStore();
      final first = LibraryStore(store: memory);
      await first.load();
      await first.toggleFavorite(sampleSong('9'));

      final second = LibraryStore(store: memory);
      await second.load();
      expect(second.isFavorite(sampleSong('9')), isTrue);
    });
  });

  group('LocalMusicService (filesystem scan, no on_audio_query)', () {
    test('parses "Artist - Title" file names', () {
      final parsed =
          LocalMusicService.parseFileName('عمرو دياب - تملي معاك.mp3');
      expect(parsed.artist, 'عمرو دياب');
      expect(parsed.title, 'تملي معاك');
    });

    test('plain file name keeps the name as title', () {
      final parsed = LocalMusicService.parseFileName('اغنية.mp3');
      expect(parsed.artist, 'فنان غير معروف');
      expect(parsed.title, 'اغنية');
    });

    test('scans a folder for audio files, skips the rest, sorts by title',
        () async {
      final dir = await Directory.systemTemp.createTemp('muse_music_test');
      try {
        final music = Directory('${dir.path}/Music')..createSync();
        File('${music.path}/عمرو دياب - تملي معاك.mp3')
            .writeAsStringSync('fake');
        File('${music.path}/اغنية ثانية.m4a').writeAsStringSync('fake');
        File('${music.path}/صورة.jpg').writeAsStringSync('fake');
        File('${dir.path}/في الجذر.wav').writeAsStringSync('fake');

        final service = LocalMusicService(
          scanRoots: [music.path],
          shallowRoots: [dir.path],
        );
        final songs = await service.loadLocalSongs();
        expect(songs, hasLength(3));
        expect(songs.map((s) => s.title),
            ['اغنية ثانية', 'تملي معاك', 'في الجذر']);
        expect(songs.every((s) => s.isLocal && !s.isPreview), isTrue);
        expect(songs.every((s) => s.isFullSong), isTrue);
        expect(songs.first.artist, 'فنان غير معروف');
        expect(songs[1].artist, 'عمرو دياب');
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('missing folders scan to an empty list', () async {
      final service = LocalMusicService(
        scanRoots: ['/no/such/folder/music'],
        shallowRoots: ['/no/such/folder'],
      );
      expect(await service.loadLocalSongs(), isEmpty);
    });
  });
}
