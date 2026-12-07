import 'package:flutter/material.dart';

import '../models/song.dart';
import '../services/app_state.dart';

/// One row in a song list: artwork, title, artist, duration,
/// favorite heart and "add to playlist" menu.
class SongTile extends StatelessWidget {
  final Song song;
  final AppState state;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  const SongTile({
    super.key,
    required this.song,
    required this.state,
    required this.onTap,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final fav = state.isFavorite(song);
    return ListTile(
      onTap: onTap,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: song.artworkUrl.isNotEmpty
            ? Image.network(song.artworkUrl,
                width: 52, height: 52, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallbackArtwork())
            : _fallbackArtwork(),
      ),
      title: Text(song.title,
          maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${song.artist}${song.isPreview ? ' • معاينة 30 ثانية' : ''}',
        maxLines: 1, overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(song.durationLabel,
              style: const TextStyle(color: Colors.white54, fontSize: 12)),
          IconButton(
            icon: Icon(fav ? Icons.favorite : Icons.favorite_border,
                color: fav ? const Color(0xFF1DB954) : Colors.white70),
            onPressed: () => state.toggleFavorite(song),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white70),
            onSelected: (value) async {
              if (value == 'add') {
                await showAddToPlaylistDialog(context, state, song);
              } else if (value == 'remove' && onRemove != null) {
                onRemove!();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                  value: 'add', child: Text('أضف لقائمة تشغيل')),
              if (onRemove != null)
                const PopupMenuItem(
                    value: 'remove', child: Text('احذف من القائمة')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _fallbackArtwork() => Container(
        width: 52,
        height: 52,
        color: const Color(0xFF282828),
        child: const Icon(Icons.music_note, color: Color(0xFF1DB954)),
      );
}

/// Dialog listing existing playlists; also offers creating a new one.
Future<void> showAddToPlaylistDialog(
    BuildContext context, AppState state, Song song) async {
  final playlists = state.library.playlists.keys.toList();
  final chosen = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('أضف لقائمة تشغيل'),
      content: playlists.isEmpty
          ? const Text('لسه مفيش قوائم تشغيل — اعمل واحدة جديدة الأول')
          : SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: playlists.length,
                itemBuilder: (_, i) => ListTile(
                  title: Text(playlists[i]),
                  onTap: () => Navigator.of(ctx).pop(playlists[i]),
                ),
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop('__new__'),
          child: const Text('قائمة جديدة'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('إلغاء'),
        ),
      ],
    ),
  );
  if (chosen == null) return;
  if (chosen == '__new__') {
    if (!context.mounted) return;
    final name = await showCreatePlaylistDialog(context);
    if (name != null && name.trim().isNotEmpty) {
      await state.createPlaylist(name.trim());
      await state.addSongToPlaylist(name.trim(), song);
    }
  } else {
    await state.addSongToPlaylist(chosen, song);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('اتضافت لقائمة "$chosen"')),
      );
    }
  }
}

Future<String?> showCreatePlaylistDialog(BuildContext context) async {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('قائمة تشغيل جديدة'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'اسم القائمة'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(controller.text),
          child: const Text('إنشاء'),
        ),
      ],
    ),
  );
}
