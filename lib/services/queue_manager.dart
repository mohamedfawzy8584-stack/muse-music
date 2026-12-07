import 'dart:math';

import '../models/song.dart';

/// Repeat modes for the player queue.
enum RepeatMode { off, all, one }

/// Pure queue logic: next / previous / shuffle / repeat.
/// Kept free of audio plugins so it can be unit-tested.
class QueueManager {
  List<Song> _queue = [];
  int _index = -1;
  bool shuffle = false;
  RepeatMode repeat = RepeatMode.off;
  final Random _random;

  QueueManager({Random? random}) : _random = random ?? Random();

  List<Song> get queue => List.unmodifiable(_queue);
  int get index => _index;
  Song? get current => (_index >= 0 && _index < _queue.length)
      ? _queue[_index]
      : null;
  bool get hasNext => _queue.isNotEmpty && _index < _queue.length - 1;
  bool get hasPrevious => _queue.isNotEmpty && _index > 0;

  void setQueue(List<Song> songs, {int startIndex = 0}) {
    _queue = List.of(songs);
    _index = songs.isEmpty ? -1 : startIndex.clamp(0, songs.length - 1);
  }

  void addToQueue(Song song) {
    _queue.add(song);
    if (_index == -1) _index = 0;
  }

  /// Move to the next track. Returns the new current song, or null when
  /// the queue is finished (repeat off and already at the end).
  Song? next() {
    if (_queue.isEmpty || _index == -1) return null;
    if (repeat == RepeatMode.one) return current;
    if (shuffle) {
      if (_queue.length == 1) return current;
      var next = _index;
      while (next == _index) {
        next = _random.nextInt(_queue.length);
      }
      _index = next;
      return current;
    }
    if (_index < _queue.length - 1) {
      _index++;
      return current;
    }
    if (repeat == RepeatMode.all) {
      _index = 0;
      return current;
    }
    return null;
  }

  Song? previous() {
    if (_queue.isEmpty || _index == -1) return null;
    if (repeat == RepeatMode.one) return current;
    if (_index > 0) {
      _index--;
      return current;
    }
    if (repeat == RepeatMode.all) {
      _index = _queue.length - 1;
      return current;
    }
    return null;
  }

  void toggleShuffle() => shuffle = !shuffle;

  void cycleRepeat() {
    repeat = switch (repeat) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    };
  }
}
