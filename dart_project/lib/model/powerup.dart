import 'package:dart_project/common.dart';

typedef PowerupCreator = Powerup Function();

abstract class Powerup extends FloorBlock {
  Powerup();

  @override
  bool onEnter(Player player) {
    modifyPlayer(player);
    return true;
  }

  void modifyPlayer(Player player);
}

class FireUp extends Powerup {
  FireUp();

  @override
  void modifyPlayer(Player player) {
    player.bombRadius++;
  }
}

class BombUp extends Powerup {
  BombUp();

  @override
  void modifyPlayer(Player player) {
    player.bombLimit++;
  }
}

class SpeedUp extends Powerup {
  SpeedUp();

  @override
  void modifyPlayer(Player player) {
    player.v += 0.5;
  }
}
