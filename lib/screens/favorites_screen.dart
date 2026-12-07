import 'package:flutter/material.dart';

import '../services/app_state.dart';
import '../widgets/song_tile.dart';

/// Favorites tab: all hearted songs, from search results and local files.
class FavoritesScreen extends StatelessWidget {
  final AppState state;
  const FavoritesScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final favs = state.library.favorites;
        if (favs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.favorite_border,
                      size: 56, color: Colors.white38),
                  SizedBox(height: 16),
                  Text('لسه مفيش أغاني مفضلة',
                      style: TextStyle(fontSize: 16)),
                  SizedBox(height: 8),
                  Text(
                    'دوس على القلب ♥ جنب أي أغنية عشان تظهر هنا',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54),
                  ),
                ],
              ),
            ),
          );
        }
        return ListView.builder(
          itemCount: favs.length,
          itemBuilder: (_, i) => SongTile(
            song: favs[i],
            state: state,
            onTap: () => state.player.playSongs(favs, startIndex: i),
          ),
        );
      },
    );
  }
}
