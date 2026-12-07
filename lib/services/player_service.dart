import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../models/song.dart';
import 'queue_manager.dart';

/// Audio playback with background support (notification + lock screen).
/// Wraps just_audio; queue logic lives in [QueueManager].
class PlayerService extends ChangeNotifier {
  final AudioPlayer _player;
  final QueueManager queue = QueueManager();

  Song? _current;
  bool _playing = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  PlayerService({AudioPlayer? player}) : _player = player ?? AudioPlayer() {
    _player.playbackEventStream.listen((_) {
      final playing = _player.playing;
      if (playing != _playing) {
        _playing = playing;
        notifyListeners();
      }
    });
    _player.positionStream.listen((p) {
      _position = p;
      notifyListeners();
    });
    _player.durationStream.listen((d) {
      if (d != null) {
        _duration = d;
        notifyListeners();
      }
    });
    _player.processingStateStream.listen((state) async {
      if (state == ProcessingState.completed) {
        await playNext();
      }
    });
  }

  Song? get current => _current;
  bool get isPlaying => _playing;
  Duration get position => _position;
  Duration get duration => _duration;
  bool get shuffle => queue.shuffle;
  RepeatMode get repeat => queue.repeat;

  MediaItem _toMediaItem(Song song) => MediaItem(
        id: song.audioUrl,
        album: song.album,
        title: song.title,
        artist: song.artist,
        artUri: song.artworkUrl.isNotEmpty ? Uri.parse(song.artworkUrl) : null,
        duration: Duration(milliseconds: song.durationMs),
      );

  Future<void> playSongs(List<Song> songs, {int startIndex = 0}) async {
    if (songs.isEmpty) return;
    queue.setQueue(songs, startIndex: startIndex);
    await _playCurrent();
  }

  Future<void> _playCurrent() async {
    final song = queue.current;
    if (song == null) return;
    _current = song;
    final source = song.isLocal
        ? AudioSource.file(song.audioUrl, tag: _toMediaItem(song))
        : AudioSource.uri(Uri.parse(song.audioUrl),
            tag: _toMediaItem(song));
    try {
      await _player.setAudioSource(source);
      await _player.play();
    } catch (e) {
      debugPrint('تعذر تشغيل الأغنية: $e');
      await playNext();
    }
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else if (_current != null) {
      await _player.play();
    }
  }

  Future<void> playNext() async {
    final next = queue.next();
    if (next == null) {
      await _player.stop();
      _playing = false;
      notifyListeners();
      return;
    }
    await _playCurrent();
  }

  Future<void> playPrevious() async {
    if (_position > const Duration(seconds: 3)) {
      await seek(Duration.zero);
      return;
    }
    final prev = queue.previous();
    if (prev != null) await _playCurrent();
  }

  Future<void> seek(Duration position) => _player.seek(position);

  void toggleShuffle() {
    queue.toggleShuffle();
    notifyListeners();
  }

  void cycleRepeat() {
    queue.cycleRepeat();
    notifyListeners();
  }

  Future<void> disposePlayer() async {
    await _player.dispose();
  }
}
