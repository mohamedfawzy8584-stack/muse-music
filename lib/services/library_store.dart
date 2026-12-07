import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/song.dart';

/// Minimal key/value storage so the library logic can be tested with an
/// in-memory fake instead of SharedPreferences.
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);
}

class SharedPrefsStore implements KeyValueStore {
  @override
  Future<String?> read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  @override
  Future<void> write(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}

/// Favorites and playlists, stored locally on the phone.
/// No account, no server, no subscription.
class LibraryStore {
  static const _favoritesKey = 'muse_music_favorites';
  static const _playlistsKey = 'muse_music_playlists';

  final KeyValueStore _store;
  List<Song> _favorites = [];
  Map<String, List<Song>> _playlists = {};
  bool _loaded = false;

  LibraryStore({KeyValueStore? store}) : _store = store ?? SharedPrefsStore();

  List<Song> get favorites => List.unmodifiable(_favorites);
  Map<String, List<Song>> get playlists =>
      Map.unmodifiable(_playlists.map((k, v) => MapEntry(k, List.of(v))));

  Future<void> load() async {
    if (_loaded) return;
    final favRaw = await _store.read(_favoritesKey);
    if (favRaw != null) {
      _favorites = _decodeSongs(favRaw);
    }
    final plRaw = await _store.read(_playlistsKey);
    if (plRaw != null) {
      final map = jsonDecode(plRaw) as Map<String, dynamic>;
      _playlists = map.map((k, v) => MapEntry(
          k, (v as List).map((e) => Song.fromJson(e as Map<String, dynamic>)).toList()));
    }
    _loaded = true;
  }

  static List<Song> _decodeSongs(String raw) {
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Song.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveFavorites() => _store.write(
      _favoritesKey, jsonEncode(_favorites.map((s) => s.toJson()).toList()));

  Future<void> _savePlaylists() => _store.write(
      _playlistsKey,
      jsonEncode(_playlists.map((k, v) =>
          MapEntry(k, v.map((s) => s.toJson()).toList()))));

  bool isFavorite(Song song) => _favorites.any((s) => s.key == song.key);

  Future<void> toggleFavorite(Song song) async {
    if (isFavorite(song)) {
      _favorites.removeWhere((s) => s.key == song.key);
    } else {
      _favorites.add(song);
    }
    await _saveFavorites();
  }

  Future<bool> createPlaylist(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || _playlists.containsKey(trimmed)) return false;
    _playlists[trimmed] = [];
    await _savePlaylists();
    return true;
  }

  Future<bool> renamePlaylist(String oldName, String newName) async {
    final trimmed = newName.trim();
    if (!_playlists.containsKey(oldName) ||
        trimmed.isEmpty ||
        _playlists.containsKey(trimmed)) {
      return false;
    }
    final songs = _playlists.remove(oldName)!;
    _playlists[trimmed] = songs;
    await _savePlaylists();
    return true;
  }

  Future<void> deletePlaylist(String name) async {
    _playlists.remove(name);
    await _savePlaylists();
  }

  Future<bool> addToPlaylist(String name, Song song) async {
    final list = _playlists[name];
    if (list == null) return false;
    if (list.any((s) => s.key == song.key)) return false;
    list.add(song);
    await _savePlaylists();
    return true;
  }

  Future<void> removeFromPlaylist(String name, Song song) async {
    _playlists[name]?.removeWhere((s) => s.key == song.key);
    await _savePlaylists();
  }
}
