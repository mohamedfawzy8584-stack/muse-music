import 'package:flutter/material.dart';

import '../models/song.dart';
import '../services/app_state.dart';
import '../services/queue_manager.dart';

/// Full player screen: artwork, controls, seek bar, shuffle, repeat.
class PlayerScreen extends StatelessWidget {
  final AppState state;
  const PlayerScreen({super.key, required this.state});

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state.player,
      builder: (context, _) {
        final player = state.player;
        final Song? song = player.current;
        if (song == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('المشغل')),
            body: const Center(
                child: Text('اختار أغنية الأول عشان تشتغل هنا')),
          );
        }
        final duration =
            player.duration.inMilliseconds > 0 ? player.duration : Duration(milliseconds: song.durationMs);
        final position = player.position > duration ? duration : player.position;
        final isFav = state.isFavorite(song);
        return Scaffold(
          appBar: AppBar(
            title: Text(song.album.isNotEmpty ? song.album : 'Muse Music'),
            centerTitle: true,
          ),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: song.artworkUrl.isNotEmpty
                      ? Image.network(song.artworkUrl,
                          width: 280, height: 280, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _bigArtwork())
                      : _bigArtwork(),
                ),
                const SizedBox(height: 24),
                Text(song.title,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text(song.artist,
                    style:
                        const TextStyle(fontSize: 16, color: Colors.white70)),
                if (song.isPreview)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Chip(
                      label: Text('معاينة 30 ثانية — iTunes',
                          style: TextStyle(fontSize: 12)),
                      backgroundColor: Color(0xFF282828),
                    ),
                  ),
                const SizedBox(height: 24),
                Slider(
                  value: position.inMilliseconds.toDouble(),
                  min: 0,
                  max: duration.inMilliseconds.toDouble(),
                  activeColor: const Color(0xFF1DB954),
                  onChanged: (v) =>
                      player.seek(Duration(milliseconds: v.toInt())),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_fmt(position),
                        style: const TextStyle(color: Colors.white54)),
                    Text(_fmt(duration),
                        style: const TextStyle(color: Colors.white54)),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: Icon(Icons.shuffle,
                          color: player.shuffle
                              ? const Color(0xFF1DB954)
                              : Colors.white70),
                      onPressed: player.toggleShuffle,
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_previous, size: 40),
                      onPressed: player.playPrevious,
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFF1DB954),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        iconSize: 48,
                        icon: Icon(
                            player.isPlaying ? Icons.pause : Icons.play_arrow,
                            color: Colors.black),
                        onPressed: player.togglePlayPause,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.skip_next, size: 40),
                      onPressed: player.playNext,
                    ),
                    IconButton(
                      icon: Icon(
                        player.repeat == RepeatMode.one
                            ? Icons.repeat_one
                            : Icons.repeat,
                        color: player.repeat == RepeatMode.off
                            ? Colors.white70
                            : const Color(0xFF1DB954),
                      ),
                      onPressed: player.cycleRepeat,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                IconButton(
                  icon: Icon(isFav ? Icons.favorite : Icons.favorite_border,
                      color: isFav
                          ? const Color(0xFF1DB954)
                          : Colors.white70),
                  onPressed: () => state.toggleFavorite(song),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bigArtwork() => Container(
        width: 280,
        height: 280,
        color: const Color(0xFF282828),
        child: const Icon(Icons.music_note,
            size: 100, color: Color(0xFF1DB954)),
      );
}
