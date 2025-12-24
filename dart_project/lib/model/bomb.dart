import 'dart:math';
import 'package:dart_project/constants.dart';
import 'package:dart_project/common.dart';
import 'package:dart_project/model/powerup.dart';

abstract class Bomb implements Block {
  final int row;
  final int col;
  int radius;
  int timeDetonation = 21;
  int frame = 0;
  bool _collidable =
      false; // cant collide when placed initially (di makakawala player otherwise)

  Bomb(this.row, this.col, this.radius);

  @override
  bool onEnter(Player player) => !_collidable;

  void setCollision() {
    _collidable = true;
  }

  void explode(Grid wallGrid, Grid bombGrid, List<PowerupCreator> powerups);
  bool explodeCell(
    int r,
    int c,
    Grid wallGrid,
    Grid bombGrid,
    List<PowerupCreator> powerups,
  );
}

class NormalBomb extends Bomb {
  NormalBomb(super.row, super.col, super.radius);

  @override
  void explode(Grid wallGrid, Grid bombGrid, List<PowerupCreator> powerups) {
    explodeCell(row, col, wallGrid, bombGrid, powerups);

    for (int i = 1; i <= radius; i++) {
      int r = row - i;
      if (r < 0) break;
      if (!explodeCell(r, col, wallGrid, bombGrid, powerups)) break;
    }

    for (int i = 1; i <= radius; i++) {
      int r = row + i;
      if (r >= gridRows) break;
      if (!explodeCell(r, col, wallGrid, bombGrid, powerups)) break;
    }

    for (int i = 1; i <= radius; i++) {
      int c = col - i;
      if (c < 0) break;
      if (!explodeCell(row, c, wallGrid, bombGrid, powerups)) break;
    }

    for (int i = 1; i <= radius; i++) {
      int c = col + i;
      if (c >= gridCols) break;
      if (!explodeCell(row, c, wallGrid, bombGrid, powerups)) break;
    }
  }

  @override
  bool explodeCell(
    int r,
    int c,
    Grid wallGrid,
    Grid bombGrid,
    List<PowerupCreator> powerups,
  ) {
    if (wallGrid.blocks[r][c] is HardBlock) return false;

    if (wallGrid.blocks[r][c] is SoftBlock) {
      int pupSpawn = Random().nextInt(100);
      if (pupSpawn >= 0 && pupSpawn < 10) {
        final idx = Random().nextInt(powerups.length);
        wallGrid.blocks[r][c] = powerups[idx]();
      } else {
        wallGrid.blocks[r][c] = FloorBlock();
      }
    }

    final b = bombGrid.blocks[r][c];
    if (b is Bomb) {
      b.timeDetonation = 0;
    }

    bombGrid.blocks[r][c] = Explosion();
    return true;
  }
}

class Explosion implements Block {
  int timeLeft = 2;

  Explosion();

  @override
  bool onEnter(Player player) {
    player.die();
    return true;
  }
}
