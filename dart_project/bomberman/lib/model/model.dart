import 'package:bomberman/common.dart';
import 'package:bomberman/model/block.dart';

import 'grid.dart';
import 'player.dart';
import 'bomb.dart';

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
    for (int i = 0; i < gridRows; i++) {
      for (int j = 0; j < gridCols; j++) {
        var bomb = bombGrid.blocks[i][j];
        print("${i}, ${j}");
        if (bomb is Bomb) {
          bomb.timeDetonation -= 1;
          print(bomb.timeDetonation);
          if (bomb.timeDetonation <= 0) {
            bomb.explode(wallGrid, bombGrid);
            bombGrid.blocks[i][j] = FloorBlock(i, j);
          }
        }
      }
    }
  }
}
