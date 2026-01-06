import 'package:just_audio/just_audio.dart';

class AudioManager {
  static final AudioManager _instance = AudioManager._internal();
  factory AudioManager() => _instance;
  AudioManager._internal();

  final Map<String, AudioPlayer> _preloaded = {};
  final AudioPlayer _sfxPlayer = AudioPlayer();

  Future<void> init() async {
    await _preload('Victory0.mp3');
    await _preload('Lose.mp3');
    await _preload('Draw0.mp3');
    await _preload('Explosion0.mp3');
    await _preload('PowerUp2.mp3');
    await _preload('Dead1.mp3');
  }

  Future<void> _preload(String asset) async {
    try {
      final player = AudioPlayer();
      await player.setAsset('assets/audios/$asset', preload: true);
      _preloaded[asset] = player;
    } catch (e) {
      print("Error preloading $asset: $e");
    }
  }

  Future<void> playUI(String asset) async {
    final player = _preloaded[asset];
    if (player != null) {
      try {
        player.seek(Duration.zero);
        player.play();
      } catch (e) {
        print("Audio playback error: $e");
      }
    }
  }

  void playEffect(String asset) {
    final player = _preloaded[asset];
    if (player != null) {
      player.seek(Duration.zero).then((_) => player.play()).catchError((e) {
        print("Effect error: $e");
      });
    }
  }

  void dispose() {
    for (var player in _preloaded.values) {
      player.dispose();
    }
    _sfxPlayer.dispose();
  }
}
