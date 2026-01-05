import 'package:dart_project/server/model_common.dart';

class BomberModel {
  late Grid wallGrid;
  late Grid bombGrid;
  late List<Player> players;
  late List<PowerupCreator> powerups;
  late int _ticksLeft; // 10 mins

  Player? winner;
  bool isGameDone = false;

  BomberModel(
    this.wallGrid,
    this.bombGrid,
    this.players,
    this.powerups,
    this._ticksLeft,
  );

  void updateObjects() {
    if (isGameDone) return;

    _ticksLeft--;
    if (_ticksLeft <= 0) {
      isGameDone = true;
    }

    _updateBombs();
    _updatePlayer();
    _updateExplosions();
    _updatePowerups();
  }

  void updateAfterGameOver() {
    _updateBombs();
    _updatePlayer();
    _updateExplosions();
    _updatePowerups();
  }

  void _updatePlayer() {
    int alive = players.length;

    for (Player player in players) {
      player.updatePlayer();
      _checkPlayerDeath(player);
    }

    for (Player player in players) {
      if (!player.alive) {
        alive--;
      }
    }

    if (alive == 1 && players.length > 1) {
      for (Player player in players) {
        if (player.alive) {
          winner = player;
          print(winner!.playerID);
          isGameDone = true;
        }
      }
    } else if (alive == 0) {
      isGameDone = true;
      print("Draw");
    }
  }

  void _checkPlayerDeath(Player player) {
    for (Cell cell in player.currCollidingCells) {
      if (bombGrid.getBlockAt(cell.first, cell.second) is Explosion) {
        player.die(); // :(
      }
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
        final block = bombGrid.getBlockAt(r, c);
        if (block is Explosion) {
          block.timeLeft--;
          if (block.timeLeft <= 0) {
            bombGrid.setBlockAt(r, c, FloorBlock());
          }
        }
      }
    }
  }

  void _updatePowerups() {
    for (int r = 0; r < gridRows; r++) {
      for (int c = 0; c < gridCols; c++) {
        Block block = wallGrid.getBlockAt(r, c);
        if (block is Powerup) {
          if (block.consumed) {
            wallGrid.setBlockAt(r, c, FloorBlock());
          }
        }
      }
    }
  }

  int get gridRows => wallGrid.rows;
  int get gridCols => wallGrid.cols;
  int get ticks => _ticksLeft;
}
