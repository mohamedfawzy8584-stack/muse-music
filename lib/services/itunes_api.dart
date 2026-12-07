import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/song.dart';

/// Free iTunes Search API — no key, no login, no subscription.
/// Returns 30-second song previews (previewUrl).
class ItunesApi {
  static const _base = 'https://itunes.apple.com/search';
  final http.Client _client;

  ItunesApi({http.Client? client}) : _client = client ?? http.Client();

  /// Search songs. [term] may be an artist, a song title or both.
  /// [country] defaults to EG so Egyptian store results come first when
  /// available; falls back to US if nothing is found.
  Future<List<Song>> searchSongs(String term, {String country = 'EG'}) async {
    final results = await _search(term, country: country);
    if (results.isEmpty && country != 'US') {
      return _search(term, country: 'US');
    }
    return results;
  }

  Future<List<Song>> _search(String term, {required String country}) async {
    final uri = Uri.parse(_base).replace(queryParameters: {
      'term': term,
      'media': 'music',
      'entity': 'song',
      'country': country,
      'limit': '25',
      'lang': 'ar_eg',
    });
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception('فشل البحث (${response.statusCode})');
    }
    return parseSearchResponse(response.body);
  }

  /// Pure parsing, unit-tested.
  static List<Song> parseSearchResponse(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final results = data['results'] as List<dynamic>? ?? [];
    return results
        .whereType<Map<String, dynamic>>()
        .where((e) => e['previewUrl'] != null)
        .map(Song.fromItunes)
        .toList();
  }

  /// A few popular searches to fill the Discover screen on first open.
  static const List<String> discoverTerms = [
    'Amr Diab',
    'Tamer Hosny',
    'Sherine',
    'Angham',
    'Mohamed Hamaki',
    'Nancy Ajram',
  ];
}
