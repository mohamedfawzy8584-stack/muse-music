import 'package:flutter/material.dart';

import '../services/app_state.dart';
import '../widgets/song_tile.dart';

/// Local music tab: full-length songs found on the phone.
class LocalScreen extends StatelessWidget {
  final AppState state;
  const LocalScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        if (state.localLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.localPermissionDenied) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.folder_off,
                      size: 56, color: Colors.white38),
                  const SizedBox(height: 16),
                  const Text(
                    'محتاج إذن الوصول للصوتيات عشان أشوف أغاني موبايلك',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: state.loadLocalSongs,
                    child: const Text('اسمح بالوصول'),
                  ),
                ],
              ),
            ),
          );
        }
        if (state.localSongs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.music_off,
                      size: 56, color: Colors.white38),
                  const SizedBox(height: 16),
                  const Text(
                    'مفيش أغاني على موبايلك لسه',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'انقل ملفات MP3 لموبايلك، أو حمّل أغاني مجانية، وبعدين دوس تحديث',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: state.loadLocalSongs,
                    icon: const Icon(Icons.refresh),
                    label: const Text('تحديث'),
                  ),
                ],
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: state.loadLocalSongs,
          child: ListView.builder(
            itemCount: state.localSongs.length,
            itemBuilder: (_, i) {
              final song = state.localSongs[i];
              return SongTile(
                song: song,
                state: state,
                onTap: () => state.player.playSongs(
                  state.localSongs,
                  startIndex: i,
                ),
              );
            },
          ),
        );
      },
    );
  }
}
