import 'package:dart_project/common.dart';
import 'package:dart_project/constants.dart';
import 'package:dart_project/model/powerup.dart';

class BomberModel {
  late Grid wallGrid;
  late Grid bombGrid;
  late Player player;
  late List<PowerupCreator> powerups;

  int secondsLeft = 600;
  bool gameOver = false;

  BomberModel(this.wallGrid, this.bombGrid, this.player, this.powerups);

  void updateObjects() {
    if (gameOver) return;

    secondsLeft--;
    // if (secondsLeft <= 0) {
    //   gameOver = true;
    //   return;
    // }

    // final List<Bomb> bombsToExplode = [];

    // for (int r = 0; r < gridRows; r++) {
    //   for (int c = 0; c < gridCols; c++) {
    //     final block = bombGrid.blocks[r][c];

    //     if (block is Bomb) {
    //       block.timeDetonation--;
    //       if (block.timeDetonation <= 0) {
    //         bombsToExplode.add(block);
    //       }
    //     }
    //   }
    // }

    print('${player.v}, ${player.bombLimit}, ${player.bombRadius}');
    for (Bomb bomb in player.bombs) {
      if (bomb.timeDetonation % 3 == 0) {
        bomb.frame = (bomb.frame + 1) % 3;
      }
      bomb.timeDetonation--;
      if (bomb.timeDetonation <= 0) {
        player.bombsToExplode.add(bomb);
      }
    }

    for (final bomb in player.bombsToExplode) {
      player.bombs.remove(bomb);
      bomb.explode(wallGrid, bombGrid, powerups);
      player.bombPlaced--;
    }

    player.bombsToExplode = [];

    for (int r = 0; r < gridRows; r++) {
      for (int c = 0; c < gridCols; c++) {
        final block = bombGrid.blocks[r][c];
        if (block is Explosion) {
          block.timeLeft--;
          if (block.timeLeft <= 0) {
            bombGrid.blocks[r][c] = FloorBlock();
          }
        }

        if (block is Powerup) {
          if (block.consumed) {
            bombGrid.blocks[r][c] = FloorBlock();
          }
        }
      }
    }

    _checkPlayerDeath();
  }

  void _checkPlayerDeath() {
    final pos = player.convertToGrid(player.x, player.y);
    // print([player.x, player.y, pos]);
    if (bombGrid.blocks[pos[0]][pos[1]] is Explosion) {
      player.die();
      gameOver = true;
    }
  }

  int get gridRows => wallGrid.gridRows;
  int get gridCols => wallGrid.gridCols;
}
