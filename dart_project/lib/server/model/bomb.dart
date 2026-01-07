import 'package:dart_project/server/model_common.dart';

abstract class Bomb implements Block {
  final int _row;
  final int _col;
  int _radius;
  int _timeDetonation = fps * 3;
  bool _collidable = false;

  Bomb(this._row, this._col, this._radius);

  @override
  bool onEnter(Player player) => !_collidable;

  @override
  bool canPlaceBomb() {
    return false;
  }

  void setCollision() {
    _collidable = true;
  }

  void decrTime() {
    _timeDetonation--;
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
  bool get collidable => _collidable;
}

class NormalBomb extends Bomb {
  NormalBomb(super.row, super.col, super.radius);

  @override
  void explode(Grid wallGrid, Grid bombGrid, List<PowerupCreator> powerups) {
    bombGrid.setBlockAt(_row, _col, Explosion(this));

    for (int i = 1; i <= _radius; i++) {
      int r = _row - i;
      if (r < 0) break;
      if (!explodeCell(r, _col, wallGrid, bombGrid, powerups)) break;
    }

    for (int i = 1; i <= _radius; i++) {
      int r = _row + i;
      if (r >= wallGrid.rows) break;
      if (!explodeCell(r, _col, wallGrid, bombGrid, powerups)) break;
    }

    for (int i = 1; i <= _radius; i++) {
      int c = _col - i;
      if (c < 0) break;
      if (!explodeCell(_row, c, wallGrid, bombGrid, powerups)) break;
    }

    for (int i = 1; i <= _radius; i++) {
      int c = _col + i;
      if (c >= wallGrid.cols) break;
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
    if (wallGrid.getBlockAt(r, c) is HardBlock) return false;
    final rng = Random();
    if (wallGrid.getBlockAt(r, c) is SoftBlock) {
      int pupSpawn = rng.nextInt(100);
      if (pupSpawn >= 0 && pupSpawn < 10) {
        final idx = rng.nextInt(powerups.length);
        wallGrid.setBlockAt(r, c, powerups[idx]());
      } else {
        wallGrid.setBlockAt(r, c, FloorBlock());
      }
      return false;
    } else if (wallGrid.getBlockAt(r, c) is Powerup) {
      wallGrid.setBlockAt(r, c, FloorBlock());
    }

    final b = bombGrid.getBlockAt(r, c);
    if (b is Bomb) {
      b._timeDetonation = 0;
    }

    bombGrid.setBlockAt(r, c, Explosion(this));
    return true;
  }
}

class Explosion implements Block {
  int timeLeft = fps;
  final Bomb _bomb;
  Explosion(this._bomb);

  @override
  bool onEnter(Player player) {
    player.takeDmg();
    return true;
  }

  @override
  bool canPlaceBomb() {
    return false;
  }

  @override
  String get name => "Explosion";
  Bomb get bomb => _bomb;
}
