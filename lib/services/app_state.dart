import 'package:flutter/foundation.dart';

import '../models/song.dart';
import 'archive_api.dart';
import 'itunes_api.dart';
import 'jamendo_api.dart';
import 'library_store.dart';
import 'local_music.dart';
import 'player_service.dart';

/// Shared app state: player, library (favorites + playlists),
/// iTunes search results, full-length free songs and local files.
class AppState extends ChangeNotifier {
  final PlayerService player;
  final LibraryStore library;
  final ItunesApi itunes;
  final JamendoApi jamendo;
  final ArchiveApi archive;
  final LocalMusicService localMusic;

  AppState({
    PlayerService? player,
    LibraryStore? library,
    ItunesApi? itunes,
    JamendoApi? jamendo,
    ArchiveApi? archive,
    LocalMusicService? localMusic,
  })  : player = player ?? PlayerService(),
        library = library ?? LibraryStore(),
        itunes = itunes ?? ItunesApi(),
        jamendo = jamendo ?? JamendoApi(),
        archive = archive ?? ArchiveApi(),
        localMusic = localMusic ?? LocalMusicService() {
    this.player.addListener(notifyListeners);
  }

  // --- Discover (iTunes previews) ---
  List<Song> discoverSongs = [];
  bool discoverLoading = false;
  String? discoverError;
  String discoverQuery = '';

  Future<void> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    discoverQuery = q;
    discoverLoading = true;
    discoverError = null;
    notifyListeners();
    try {
      discoverSongs = await itunes.searchSongs(q);
      if (discoverSongs.isEmpty) {
        discoverError = 'مفيش نتائج لـ "$q" — جرّب اسم فنان أو أغنية تانية';
      }
    } catch (e) {
      discoverError = 'حصلت مشكلة في البحث، اتأكد من النت وحاول تاني';
      discoverSongs = [];
    }
    discoverLoading = false;
    notifyListeners();
  }

  Future<void> loadDiscoverDefaults() async {
    if (discoverSongs.isNotEmpty || discoverLoading) return;
    discoverLoading = true;
    notifyListeners();
    final all = <Song>[];
    for (final term in ItunesApi.discoverTerms.take(3)) {
      try {
        all.addAll(await itunes.searchSongs(term));
      } catch (_) {}
      if (all.length >= 12) break;
    }
    discoverSongs = all.take(15).toList();
    discoverLoading = false;
    notifyListeners();
  }

  // --- Full songs (Jamendo, with Internet Archive fallback) ---
  List<Song> fullSongs = [];
  bool fullLoading = false;
  String? fullError;
  String fullQuery = '';
  // 'jamendo' or 'archive' — shown in the UI so the user knows the source.
  String fullSource = 'jamendo';

  Future<void> loadFullSongs() async {
    if (fullSongs.isNotEmpty || fullLoading) return;
    fullLoading = true;
    fullError = null;
    notifyListeners();
    await _fetchFullSongs();
    fullLoading = false;
    notifyListeners();
  }

  Future<void> searchFullSongs(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    fullQuery = q;
    fullLoading = true;
    fullError = null;
    notifyListeners();
    await _fetchFullSongs(term: q);
    fullLoading = false;
    notifyListeners();
  }

  /// Jamendo first; if it fails (e.g. its demo client id is rejected),
  /// fall back to the Internet Archive so the tab still plays full songs.
  Future<void> _fetchFullSongs({String? term}) async {
    try {
      final songs = term == null
          ? await jamendo.getTrending()
          : await jamendo.searchTracks(term);
      if (songs.isNotEmpty) {
        fullSongs = songs;
        fullSource = 'jamendo';
        return;
      }
    } catch (_) {
      // Fall through to the Archive fallback below.
    }
    try {
      fullSongs = await archive.getFreeMusic(term: term);
      fullSource = 'archive';
      if (fullSongs.isEmpty) {
        fullError = 'مفيش نتائج لـ "${term ?? ''}" — جرّب كلمة تانية';
      }
    } catch (_) {
      fullSongs = [];
      fullError = 'حصلت مشكلة في تحميل الأغاني الكاملة، '
          'اتأكد من النت وحاول تاني';
    }
  }

  // --- Local files ---
  List<Song> localSongs = [];
  bool localLoading = false;
  bool localPermissionDenied = false;

  Future<void> loadLocalSongs() async {
    localLoading = true;
    localPermissionDenied = false;
    notifyListeners();
    final granted = await localMusic.ensurePermission();
    if (!granted) {
      localPermissionDenied = true;
      localLoading = false;
      notifyListeners();
      return;
    }
    try {
      localSongs = await localMusic.loadLocalSongs();
    } catch (_) {
      localSongs = [];
    }
    localLoading = false;
    notifyListeners();
  }

  // --- Library ---
  Future<void> initLibrary() async {
    await library.load();
    notifyListeners();
  }

  Future<void> toggleFavorite(Song song) async {
    await library.toggleFavorite(song);
    notifyListeners();
  }

  /// Rebuild listeners after the library changed outside AppState methods.
  void refresh() => notifyListeners();

  bool isFavorite(Song song) => library.isFavorite(song);

  Future<bool> createPlaylist(String name) async {
    final ok = await library.createPlaylist(name);
    if (ok) notifyListeners();
    return ok;
  }

  Future<void> addSongToPlaylist(String name, Song song) async {
    await library.addToPlaylist(name, song);
    notifyListeners();
  }
}
