import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'screens/discover_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/full_songs_screen.dart';
import 'screens/local_screen.dart';
import 'screens/player_screen.dart';
import 'screens/playlists_screen.dart';
import 'services/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.muse.music.channel.audio',
    androidNotificationChannelName: 'Muse Music',
    androidNotificationOngoing: true,
  );
  final state = AppState();
  await state.initLibrary();
  runApp(MuseMusicApp(state: state));
}

class MuseMusicApp extends StatelessWidget {
  final AppState state;
  const MuseMusicApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Muse Music',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'EG'),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        primaryColor: const Color(0xFF1DB954),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF1DB954),
          surface: Color(0xFF181818),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF121212),
          elevation: 0,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF181818),
          selectedItemColor: Color(0xFF1DB954),
          unselectedItemColor: Colors.white54,
          type: BottomNavigationBarType.fixed,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1DB954),
            foregroundColor: Colors.black,
          ),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Color(0xFF282828),
        ),
      ),
      home: HomeShell(state: state),
    );
  }
}

class HomeShell extends StatefulWidget {
  final AppState state;
  const HomeShell({super.key, required this.state});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.state.loadLocalSongs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final pages = [
      DiscoverScreen(state: state),
      FullSongsScreen(state: state),
      LocalScreen(state: state),
      PlaylistsScreen(state: state),
      FavoritesScreen(state: state),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Muse Music',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: const [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Chip(
              label: Text('من غير اشتراك',
                  style: TextStyle(fontSize: 11, color: Colors.black)),
              backgroundColor: Color(0xFF1DB954),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: pages[_tab]),
          _MiniPlayer(state: state),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.explore), label: 'اكتشف'),
          BottomNavigationBarItem(
              icon: Icon(Icons.music_note), label: 'كاملة'),
          BottomNavigationBarItem(
              icon: Icon(Icons.library_music), label: 'موسيقاي'),
          BottomNavigationBarItem(
              icon: Icon(Icons.playlist_play), label: 'قوائم التشغيل'),
          BottomNavigationBarItem(
              icon: Icon(Icons.favorite), label: 'المفضلة'),
        ],
      ),
    );
  }
}

/// Small bar above the bottom nav showing the current track.
class _MiniPlayer extends StatelessWidget {
  final AppState state;
  const _MiniPlayer({required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state.player,
      builder: (context, _) {
        final song = state.player.current;
        if (song == null) return const SizedBox.shrink();
        return GestureDetector(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => PlayerScreen(state: state)),
          ),
          child: Container(
            color: const Color(0xFF282828),
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: song.artworkUrl.isNotEmpty
                      ? Image.network(song.artworkUrl,
                          width: 40, height: 40, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.music_note))
                      : const Icon(Icons.music_note,
                          color: Color(0xFF1DB954)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(song.title,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.white54)),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                      state.player.isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.white),
                  onPressed: state.player.togglePlayPause,
                ),
                IconButton(
                  icon: const Icon(Icons.skip_next, color: Colors.white),
                  onPressed: state.player.playNext,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
