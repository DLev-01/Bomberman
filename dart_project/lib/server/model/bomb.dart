import 'dart:math';
import 'package:dart_project/common.dart';
import 'package:dart_project/server/model/powerup.dart';

abstract class Bomb implements Block {
  final int _row;
  final int _col;
  int _radius;
  int _timeDetonation = 120; // 25 ms per tick

  int _frame = 0;
  bool _collidable =
      false; // cant collide when placed initially (di makakawala player otherwise)

  Bomb(this._row, this._col, this._radius);

  @override
  bool onEnter(Player player) => !_collidable;

  void setCollision() {
    _collidable = true;
  }

  void decrTime() {
    _timeDetonation--;
    if (_timeDetonation % 10 == 0) {
      _frame = (_frame + 1) % 3;
    }
  }

  void setRadius(int r) {
    _radius = r;
  }

  void explode(Grid wallGrid, Grid bombGrid, List<PowerupCreator> powerups);
  bool explodeCell(
    int r,
    int c,
    Grid wallGrid,
    Grid bombGrid,
    List<PowerupCreator> powerups,
  );
  @override
  String get name => "Bomb";

  int get row => _row;
  int get col => _col;
  int get radius => _radius;
  int get timeDetonation => _timeDetonation;
  int get frame => _frame;
  bool get collidable => _collidable;
}

class NormalBomb extends Bomb {
  NormalBomb(super.row, super.col, super.radius);

  @override
  void explode(Grid wallGrid, Grid bombGrid, List<PowerupCreator> powerups) {
    explodeCell(_row, _col, wallGrid, bombGrid, powerups);

    for (int i = 1; i <= _radius; i++) {
      int r = _row - i;
      if (r < 0) break;
      if (!explodeCell(r, _col, wallGrid, bombGrid, powerups)) break;
    }

    for (int i = 1; i <= _radius; i++) {
      int r = _row + i;
      if (r >= wallGrid.gridRows) break;
      if (!explodeCell(r, _col, wallGrid, bombGrid, powerups)) break;
    }

    for (int i = 1; i <= _radius; i++) {
      int c = _col - i;
      if (c < 0) break;
      if (!explodeCell(_row, c, wallGrid, bombGrid, powerups)) break;
    }

    for (int i = 1; i <= _radius; i++) {
      int c = _col + i;
      if (c >= wallGrid.gridCols) break;
      if (!explodeCell(_row, c, wallGrid, bombGrid, powerups)) break;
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
    final rng = Random();
    if (wallGrid.blocks[r][c] is SoftBlock) {
      int pupSpawn = rng.nextInt(100);
      if (pupSpawn >= 0 && pupSpawn < 10) {
        final idx = rng.nextInt(powerups.length);
        wallGrid.blocks[r][c] = powerups[idx]();
      } else {
        wallGrid.blocks[r][c] = FloorBlock();
      }
    } else if (wallGrid.blocks[r][c] is Powerup) {
      wallGrid.blocks[r][c] = FloorBlock();
    }

    final b = bombGrid.blocks[r][c];
    if (b is Bomb) {
      b._timeDetonation = 0;
    }

    bombGrid.blocks[r][c] = Explosion();
    return true;
  }
}

class Explosion implements Block {
  int timeLeft = 10;
  int _frame = 0;
  Explosion();

  @override
  bool onEnter(Player player) {
    player.die();
    return true;
  }

  @override
  String get name => "Explosion";

  void incrFrame() {
    if (timeLeft % 2 == 0) {
      _frame = (_frame + 1) % 3;
    }
  }

  int get frame => _frame;
}
