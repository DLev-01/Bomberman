import 'package:dart_project/common.dart';

class BomberModel {
  late Grid wallGrid;
  late Grid bombGrid;
  late Player player;

  bool bombActive = false;
  int secondsLeft = 60;
  bool gameOver = false;

  BomberModel(this.wallGrid, this.bombGrid, this.player);

  void update() {
    if (gameOver) return;

    secondsLeft--;
    if (secondsLeft <= 0) {
      gameOver = true;
      return;
    }

    final List<Bomb> bombsToExplode = [];

    for (int r = 0; r < gridRows; r++) {
      for (int c = 0; c < gridCols; c++) {
        final block = bombGrid.blocks[r][c];

        if (block is Bomb) {
          block.timeDetonation--;
          if (block.timeDetonation <= 0) {
            bombsToExplode.add(block);
          }
        }
      }
    }

    for (final bomb in bombsToExplode) {
      bomb.explode(wallGrid, bombGrid);
      bombActive = false;
    }

    for (int r = 0; r < gridRows; r++) {
      for (int c = 0; c < gridCols; c++) {
        final block = bombGrid.blocks[r][c];
        if (block is Explosion) {
          block.timeLeft--;
          if (block.timeLeft <= 0) {
            bombGrid.blocks[r][c] = FloorBlock(r, c);
          }
        }
      }
    }

    _checkPlayerDeath();
  }

  void _checkPlayerDeath() {
    final pos = player.convertToGrid(player.x, player.y);
    if (bombGrid.blocks[pos[0]][pos[1]] is Explosion) {
      player.die();
      gameOver = true;
    }
  }

  int get gridRows => wallGrid.rows;
  int get gridCols => wallGrid.cols;
}
