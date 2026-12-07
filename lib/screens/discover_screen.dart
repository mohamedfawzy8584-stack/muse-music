import 'package:flutter/material.dart';

import '../services/app_state.dart';
import '../widgets/song_tile.dart';

/// Discover tab: search iTunes (free, no login) and play 30-second
/// previews. Honest label everywhere: these are previews, not full songs.
class DiscoverScreen extends StatefulWidget {
  final AppState state;
  const DiscoverScreen({super.key, required this.state});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.state.loadDiscoverDefaults();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (q) => state.search(q),
                decoration: InputDecoration(
                  hintText: 'ابحث عن فنان أو أغنية...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _controller.clear();
                    },
                  ),
                  filled: true,
                  fillColor: const Color(0xFF282828),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF1DB954).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 18, color: Color(0xFF1DB954)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'الأغاني هنا معاينة 30 ثانية من iTunes — مجانية ومن غير اشتراك. الأغاني الكاملة المجانية في تبويب "كاملة"، والأغاني الكاملة من ملفات موبايلك في تبويب "موسيقاي".',
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ),
            if (state.discoverLoading)
              const Expanded(
                  child: Center(child: CircularProgressIndicator())),
            if (!state.discoverLoading && state.discoverError != null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(state.discoverError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70)),
                  ),
                ),
              ),
            if (!state.discoverLoading && state.discoverError == null)
              Expanded(
                child: ListView.builder(
                  itemCount: state.discoverSongs.length,
                  itemBuilder: (_, i) {
                    final song = state.discoverSongs[i];
                    return SongTile(
                      song: song,
                      state: state,
                      onTap: () => state.player.playSongs(
                        state.discoverSongs,
                        startIndex: i,
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}
