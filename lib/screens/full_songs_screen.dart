import 'package:flutter/material.dart';

import '../services/app_state.dart';
import '../widgets/song_tile.dart';

/// "كاملة" tab: full-length free songs.
/// Primary source is Jamendo (Creative Commons, legal, no subscription);
/// when Jamendo is unavailable the app falls back to the Internet
/// Archive's free music — the banner always says which source is playing.
class FullSongsScreen extends StatefulWidget {
  final AppState state;
  const FullSongsScreen({super.key, required this.state});

  @override
  State<FullSongsScreen> createState() => _FullSongsScreenState();
}

class _FullSongsScreenState extends State<FullSongsScreen> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.state.loadFullSongs();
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
                onSubmitted: (q) => state.searchFullSongs(q),
                decoration: InputDecoration(
                  hintText: 'ابحث في الأغاني الكاملة...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => _controller.clear(),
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
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline,
                      size: 18, color: Color(0xFF1DB954)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      state.fullSource == 'jamendo'
                          ? 'أغنية كاملة — موسيقى مجانية مرخّصة من Jamendo، بتشتغل كاملة من غير اشتراك. الأغاني العربية المشهورة مش متاحة كاملة مجانًا في أي مكان قانوني.'
                          : 'أغنية كاملة — موسيقى مجانية مرخّصة من Internet Archive، بتشتغل كاملة من غير اشتراك. الأغاني العربية المشهورة مش متاحة كاملة مجانًا في أي مكان قانوني.',
                      style:
                          const TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ),
            if (state.fullLoading)
              const Expanded(
                  child: Center(child: CircularProgressIndicator())),
            if (!state.fullLoading && state.fullError != null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cloud_off,
                            size: 40, color: Colors.white38),
                        const SizedBox(height: 12),
                        Text(state.fullError!,
                            textAlign: TextAlign.center,
                            style:
                                const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => state.loadFullSongs(),
                          child: const Text('حاول تاني'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (!state.fullLoading && state.fullError == null)
              Expanded(
                child: ListView.builder(
                  itemCount: state.fullSongs.length,
                  itemBuilder: (_, i) {
                    final song = state.fullSongs[i];
                    return SongTile(
                      song: song,
                      state: state,
                      onTap: () => state.player.playSongs(
                        state.fullSongs,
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
