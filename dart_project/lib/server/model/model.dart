import 'package:dart_project/common.dart';

class BomberModel {
  late Grid wallGrid;
  late Grid bombGrid;
  late List<Player> players;
  late List<PowerupCreator> powerups;

  Player? winner;
  int secondsLeft = 600;
  bool isGameDone = false;

  BomberModel(this.wallGrid, this.bombGrid, this.players, this.powerups);

  void updateObjects() {
    if (isGameDone) return;
    secondsLeft--;

    _updateBombs();
    _updateExplosions();
    _updatePlayer();
    _updatePowerups();
  }

  void _updatePlayer() {
    int alive = players.length;
    for (Player player in players) {
      _checkPlayerDeath(player);
      if (!player.alive) {
        alive--;
      }
    }

    if (alive == 1) {
      for (Player player in players){
        if (player.alive) {
          winner = player;
          isGameDone = true;
          return;
        }
      }
    } else if (alive == 0) {
      isGameDone = true;
      return;
    }
  }

  void _checkPlayerDeath(Player player) {
    final pos = player.convertToGrid(player.posX, player.posY);
    if (bombGrid.blocks[pos[0]][pos[1]] is Explosion) {
      player.die();
    }
  }

  void _updateBombs() {
    for (Player player in players) {
      for (Bomb bomb in player.getBombs) {
        bomb.decrTime();
        if (bomb.timeDetonation <= 0) {
          player.bombsToExplode.add(bomb);
        }
      }
    }

    for (Player player in players) {
      for (final bomb in player.bombsToExplode) {
        player.removeBomb(bomb);
        bomb.explode(wallGrid, bombGrid, powerups);
        player.bombPlaced--;
      }
      player.bombsToExplode = [];
    }
  }

  void _updateExplosions() {
    for (int r = 0; r < gridRows; r++) {
      for (int c = 0; c < gridCols; c++) {
        final block = bombGrid.blocks[r][c];
        if (block is Explosion) {
          block.timeLeft--;
          block.frame = block.timeLeft % 2 == 0
              ? (block.frame + 1) % 3
              : block.frame;
          if (block.timeLeft <= 0) {
            bombGrid.blocks[r][c] = FloorBlock();
          }
        }
      }
    }
  }

  void _updatePowerups() {
    for (int r = 0; r<gridRows; r++) {
      for (int c = 0; c<gridCols; c++) {
        Block block = wallGrid.blocks[r][c];
        if (block is Powerup) {
          if (block.consumed) {
            wallGrid.blocks[r][c] = FloorBlock();
          }
        }
      }
    }
  }

  int get gridRows => wallGrid.gridRows;
  int get gridCols => wallGrid.gridCols;
}
