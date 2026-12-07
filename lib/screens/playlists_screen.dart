import 'package:flutter/material.dart';

import '../models/song.dart';
import '../services/app_state.dart';
import '../widgets/song_tile.dart';

/// Playlists tab: create / rename / delete playlists, open one to play it.
class PlaylistsScreen extends StatelessWidget {
  final AppState state;
  const PlaylistsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final names = state.library.playlists.keys.toList();
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: names.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.playlist_add,
                            size: 56, color: Colors.white38),
                        const SizedBox(height: 16),
                        const Text('لسه مفيش قوائم تشغيل',
                            style: TextStyle(fontSize: 16)),
                        const SizedBox(height: 8),
                        const Text(
                          'اعمل قائمة جديدة، وبعدين ضيف أغاني من البحث أو من موسيقاي من علامة ⋮',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: names.length,
                  itemBuilder: (_, i) {
                    final name = names[i];
                    final songs = state.library.playlists[name]!;
                    return ListTile(
                      leading: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFF282828),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.queue_music,
                            color: Color(0xFF1DB954)),
                      ),
                      title: Text(name),
                      subtitle: Text('${songs.length} أغنية'),
                      trailing: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert,
                            color: Colors.white70),
                        onSelected: (value) async {
                          if (value == 'rename') {
                            final newName =
                                await _renameDialog(context, name);
                            if (newName != null) {
                              await state.library
                                  .renamePlaylist(name, newName);
                              state.refresh();
                            }
                          } else if (value == 'delete') {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text('احذف قائمة "$name"؟'),
                                actions: [
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.of(ctx).pop(false),
                                      child: const Text('إلغاء')),
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.of(ctx).pop(true),
                                      child: const Text('حذف')),
                                ],
                              ),
                            );
                            if (ok == true) {
                              await state.library.deletePlaylist(name);
                              state.refresh();
                            }
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                              value: 'rename',
                              child: Text('تغيير الاسم')),
                          PopupMenuItem(
                              value: 'delete', child: Text('حذف القائمة')),
                        ],
                      ),
                      onTap: () => _openPlaylist(context, name, songs),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            onPressed: () async {
              final name = await showCreatePlaylistDialog(context);
              if (name != null) {
                final ok = await state.createPlaylist(name);
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('الاسم ده موجود أو فاضي')),
                  );
                }
              }
            },
            backgroundColor: const Color(0xFF1DB954),
            child: const Icon(Icons.add, color: Colors.black),
          ),
        );
      },
    );
  }

  Future<String?> _renameDialog(BuildContext context, String oldName) async {
    final controller = TextEditingController(text: oldName);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغيير اسم القائمة'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text),
              child: const Text('حفظ')),
        ],
      ),
    );
  }

  void _openPlaylist(
      BuildContext context, String name, List<Song> songs) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(name)),
          body: songs.isEmpty
              ? const Center(child: Text('القائمة دي فاضية لسه'))
              : ListView.builder(
                  itemCount: songs.length,
                  itemBuilder: (_, i) => SongTile(
                    song: songs[i],
                    state: state,
                    onTap: () => state.player.playSongs(songs, startIndex: i),
                    onRemove: () async {
                      await state.library
                          .removeFromPlaylist(name, songs[i]);
                      state.refresh();
                    },
                  ),
                ),
        ),
      ),
    );
  }
}
