import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/song.dart';

/// Internet Archive — fallback source for full-length free music
/// (netlabels collection: Creative Commons / public-domain releases).
/// Free, no key, no login, no subscription. Used when Jamendo is
/// unavailable (its public demo client id is currently rejected).
/// Audio files are served straight from archive.org/download/.
class ArchiveApi {
  final http.Client _client;

  ArchiveApi({http.Client? client}) : _client = client ?? http.Client();

  /// Most-downloaded free music, or a search when [term] is given.
  Future<List<Song>> getFreeMusic({String? term, int limit = 12}) async {
    final query = term == null || term.trim().isEmpty
        ? 'collection:(netlabels) AND mediatype:audio'
        : '(title:($term) OR creator:($term)) '
            'AND collection:(netlabels) AND mediatype:audio';
    final uri = Uri.https('archive.org', '/advancedsearch.php', {
      'q': query,
      'fl[]': ['identifier', 'title', 'creator'],
      'rows': '$limit',
      'sort[]': term == null ? 'downloads desc' : 'downloads desc',
      'output': 'json',
    });
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception('فشل تحميل الأغاني (${response.statusCode})');
    }
    final docs = parseSearchResponse(response.body);
    final songs = await Future.wait(
      docs.map((d) => _songForDoc(d)),
    );
    return songs.whereType<Song>().toList();
  }

  Future<Song?> _songForDoc(Map<String, String> doc) async {
    final id = doc['identifier']!;
    try {
      final uri = Uri.https('archive.org', '/metadata/$id');
      final response = await _client.get(uri);
      if (response.statusCode != 200) return null;
      return parseMetadata(
        identifier: id,
        title: doc['title'] ?? id,
        artist: doc['creator'] ?? 'فنان غير معروف',
        body: response.body,
      );
    } catch (_) {
      return null;
    }
  }

  /// Pure parsing, unit-tested: search docs (identifier/title/creator).
  static List<Map<String, String>> parseSearchResponse(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final docs =
        (data['response'] as Map<String, dynamic>?)?['docs'] as List? ?? [];
    return docs.whereType<Map<String, dynamic>>().map((d) {
      final title = d['title'];
      final creator = d['creator'];
      return <String, String>{
        'identifier': d['identifier']?.toString() ?? '',
        'title': title is List
            ? (title.firstOrNull?.toString() ?? '')
            : (title?.toString() ?? ''),
        'creator': creator is List
            ? (creator.firstOrNull?.toString() ?? '')
            : (creator?.toString() ?? ''),
      };
    }).where((d) => d['identifier']!.isNotEmpty).toList();
  }

  /// Pure parsing, unit-tested: pick the first MP3 file from an item's
  /// metadata and build a full-length Song. Returns null when the item
  /// has no playable MP3.
  static Song? parseMetadata({
    required String identifier,
    required String title,
    required String artist,
    required String body,
  }) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final files = data['files'] as List<dynamic>? ?? [];
    for (final f in files.whereType<Map<String, dynamic>>()) {
      final format = (f['format'] as String? ?? '').toUpperCase();
      final name = f['name'] as String? ?? '';
      if (!format.contains('MP3') || name.isEmpty) continue;
      final lengthRaw = f['length'];
      final seconds = lengthRaw is num
          ? lengthRaw.toInt()
          : int.tryParse((lengthRaw?.toString() ?? '').split('.').first) ??
              0;
      if (seconds <= 0) continue;
      return Song.fromArchive(
        identifier: identifier,
        title: title.isEmpty ? identifier : title,
        artist: artist.isEmpty ? 'فنان غير معروف' : artist,
        audioFileName: name,
        durationSeconds: seconds,
      );
    }
    return null;
  }
}
