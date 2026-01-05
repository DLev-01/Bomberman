import 'package:dart_project/server/model_common.dart';

typedef PowerupCreator = Powerup Function();

abstract class Powerup extends FloorBlock {
  bool consumed = false;
  Powerup();

  @override
  bool onEnter(Player player) {
    modifyPlayer(player);
    consumed = true;
    return true;
  }

  void modifyPlayer(Player player);
  @override
  String get name => "PUP";
}

class FireUp extends Powerup {
  FireUp();

  @override
  void modifyPlayer(Player player) {
    if (!consumed) player.bombRadius++;
  }
}

class BombUp extends Powerup {
  BombUp();

  @override
  void modifyPlayer(Player player) {
    if (!consumed) player.bombLimit++;
  }
}

class SpeedUp extends Powerup {
  final maxSpeed = 4;
  SpeedUp();

  @override
  void modifyPlayer(Player player) {
    if (player.v >= maxSpeed) return;
    if (!consumed) player.v += 1;
  }
}
