import './grid.dart';
import './player.dart';
import './bomb.dart';

class BomberModel {
  late Grid wallGrid;
  late Grid bombGrid;
  late Player player;
  List<Bomb> bombs = [];

  int gameTimer = 0;
  bool gameOver = false;

  BomberModel(this.wallGrid, this.bombGrid, this.player);

  void update() {
    if (gameOver) return;

    gameTimer++;

    for (Bomb bomb in bombs) {
      bomb.timeDetonation -= 1;
      if (bomb.timeDetonation == 0) {
        bomb.explode(wallGrid, bombGrid);
      }
    }
    bombs.removeWhere((bomb) => bomb.timeDetonation == 0);
  }
}
