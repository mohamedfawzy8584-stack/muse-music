import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/song.dart';

/// Jamendo API — full-length, Creative Commons licensed music, free,
/// no login, no subscription. The `audio` field of each track is a
/// full-length MP3 stream.
///
/// NOTE (verified 2026-12-07): the widely used public demo client id
/// below is currently rejected by Jamendo ("Invalid Client Id"). The app
/// therefore falls back to the Internet Archive when Jamendo answers
/// with an error — see [ArchiveApi]. If you register a free Jamendo
/// account and put your own client id here, Jamendo becomes the
/// primary source again.
class JamendoApi {
  static const clientId = 'b6747c1f';
  static const _base = 'https://api.jamendo.com/v3.0/tracks/';
  final http.Client _client;

  JamendoApi({http.Client? client}) : _client = client ?? http.Client();

  /// Trending full songs, most popular first.
  Future<List<Song>> getTrending({int limit = 25}) async {
    final uri = Uri.parse(_base).replace(queryParameters: {
      'client_id': clientId,
      'format': 'json',
      'limit': '$limit',
      'order': 'popularity_total',
      'audioformat': 'mp32',
    });
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception('فشل تحميل الأغاني الكاملة (${response.statusCode})');
    }
    return parseTracksResponse(response.body);
  }

  /// Search full songs by artist or title.
  Future<List<Song>> searchTracks(String term, {int limit = 25}) async {
    final uri = Uri.parse(_base).replace(queryParameters: {
      'client_id': clientId,
      'format': 'json',
      'limit': '$limit',
      'search': term,
      'audioformat': 'mp32',
    });
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception('فشل البحث (${response.statusCode})');
    }
    return parseTracksResponse(response.body);
  }

  /// Pure parsing, unit-tested. Throws when Jamendo reports an API
  /// error (e.g. invalid client id) so the caller can fall back.
  static List<Song> parseTracksResponse(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final headers = data['headers'] as Map<String, dynamic>?;
    if (headers != null && headers['status'] == 'failed') {
      throw Exception(
          'Jamendo: ${headers['error_message'] ?? 'خطأ من الخادم'}');
    }
    final results = data['results'] as List<dynamic>? ?? [];
    return results
        .whereType<Map<String, dynamic>>()
        .where((e) => (e['audio'] as String? ?? '').isNotEmpty)
        .map(Song.fromJamendo)
        .toList();
  }
}
