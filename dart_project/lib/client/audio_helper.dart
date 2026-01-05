import 'package:just_audio/just_audio.dart';

class AudioManager {
  static final AudioManager _instance = AudioManager._internal();
  factory AudioManager() => _instance;
  AudioManager._internal();

  final Map<String, AudioPlayer> _preloaded = {};

  Future<void> init() async {
    await _preload('Victory0.mp3');
    await _preload('Lose0.mp3');
    await _preload('Draw0.mp3');
    await _preload('Explosion0.mp3');
    await _preload('PowerUp2.mp3');
  }

  Future<void> _preload(String asset) async {
    final player = AudioPlayer();
    await player.setAsset('assets/audios/$asset');
    _preloaded[asset] = player;
  }

  Future<void> playUI(String asset) async {
    final player = _preloaded[asset];
    if (player != null) {
      await player.seek(Duration.zero);
      await player.play();
    }
  }

  void playEffect(String asset) {
    final player = AudioPlayer();
    player.setAsset('assets/audios/$asset').then((_) => player.play());
    player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        player.dispose();
      }
    });
  }
}
