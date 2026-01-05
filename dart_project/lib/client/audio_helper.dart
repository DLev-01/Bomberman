import 'package:just_audio/just_audio.dart';

class AudioHelper {
  final AudioPlayer _audioPlayer = AudioPlayer();

  Future<void> initialize() async {}

  Future<void> playWinAudio() async {
    await _audioPlayer.setAsset('audios/Victory0.wav');
    await _audioPlayer.play();
  }

  Future<void> playLoseAudio() async {
    await _audioPlayer.setAsset('audios/Lose0.wav');
    await _audioPlayer.play();
  }

  Future<void> playDrawAudio() async {
    await _audioPlayer.setAsset('audios/Draw0.wav');
    await _audioPlayer.play();
  }

  Future<void> playExplosionAudio() async {
    await _audioPlayer.setAsset('audios/Explosion0.wav');
    await _audioPlayer.play();
  }

  Future<void> playPowerUpAudio() async {
    await _audioPlayer.setAsset('audios/PowerUp2.wav');
    await _audioPlayer.play();
  }
}
