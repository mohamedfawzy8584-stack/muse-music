import 'package:flutter_test/flutter_test.dart';
import 'package:muse_music/models/song.dart';
import 'package:muse_music/services/itunes_api.dart';
import 'package:muse_music/services/library_store.dart';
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
}
