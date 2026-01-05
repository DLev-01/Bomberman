import 'package:dart_project/server/model_common.dart';

class Player {
  late int _x;
  late int _y;
  late final int _id;

  int v;
  bool _alive = true;
  bool _isMoving = false;

  int bombLimit = 1;
  int bombPlaced = 0;
  int bombRadius = 1;
  List<Bomb> bombsToExplode = [];
  final List<Bomb> _bombs = [];

  Dir _facing = Dir.north;

  Player(this._x, this._y, this.v, this._id);

  bool _canMove(int dx, int dy, Grid g) {
    // print(
    //   "BASE POSITION IS: ($dx, $dy) => (${(dx ~/ tileSize)}, ${(dy ~/ tileSize)})",
    // );
    for (Cell p in _collidingCells(dx, dy)) {
      Block currBlock = g.getBlockAt(p.first, p.second);
      if (!currBlock.onEnter(this)) {
        // print("COLLIDING WITH ${currBlock.name} at (${p.first}, ${p.second})");
        return false;
      } else {
        // print(
        //   "NOT COLLIDING WITH ${currBlock.name} at (${p.first}, ${p.second})",
        // );
      }
    }

    return true;
  }

  // anchored top-left
  List<Cell> _collidingCells(int dx, int dy) {
    Cell top = Cell(dx, dy);
    Cell right = Cell(dx + (tileSize - 1), dy);
    Cell bottom = Cell(dx, dy + (tileSize - 1));
    Cell bottomRight = Cell(dx + (tileSize - 1), dy + (tileSize - 1));

    return [top, right, bottom, bottomRight];
  }

  List<Cell> _playerInitArea() {
    Cell pos = Cell(_x, _y);

    List<Cell> ret = [];

    for (
      int r = max(0, pos.first - 1);
      r <= min(pos.first + 1, gridRows - 1);
      r++
    ) {
      for (
        int c = max(0, pos.second - 1);
        c <= min(pos.second + 1, gridCols - 1);
        c++
      ) {
        ret.add(Cell(r, c));
      }
    }

    return ret;
  }

  void move(Grid g, Grid bg, Dir dir) {
    int oldX = _x;
    int oldY = _y;

    switch (dir) {
      case Dir.north:
        if (_canMove(_x - v, _y, g) && _canMove(_x - v, _y, bg)) _x -= v;
        break;
      case Dir.west:
        if (_canMove(_x, _y - v, g) && _canMove(_x, _y - v, bg)) _y -= v;
        break;
      case Dir.south:
        if (_canMove(_x + v, _y, g) && _canMove(_x + v, _y, bg)) _x += v;
        break;
      case Dir.east:
        if (_canMove(_x, _y + v, g) && _canMove(_x, _y + v, bg)) _y += v;
        break;
    }

    if (oldX != _x || oldY != _y) {
      _updateBombCollision();
      _isMoving = true;
    }
    _facing = dir;
  }

  void stopPlayer() {
    _isMoving = false;
  }

  bool placeBomb(Grid bg) {
    Cell pos = Cell(_x, _y);
    int r = pos.first, c = pos.second;
    Bomb bomb = NormalBomb(r, c, bombRadius);

    if (bombPlaced < bombLimit && bg.getBlockAt(r, c) is FloorBlock) {
      bg.setBlockAt(r, c, bomb);
      _bombs.add(bomb);
      bombPlaced++;
      return true;
    }
    return false;
  }

  void _updateBombCollision() {
    for (Bomb bomb in _bombs) {
      if (!_isBombColliding(bomb)) {
        bomb.setCollision();
      }
    }
  }

  bool _isBombColliding(Bomb bomb) {
    for (Cell p in _collidingCells(_x, _y)) {
      if (bomb.row == p.first && bomb.col == p.second) {
        return true;
      }
    }
    return false;
  }

  void die() {
    _alive = false;
  }

  void removeBomb(Bomb bomb) {
    _bombs.remove(bomb);
  }

  int get posX => _x;
  int get posY => _y;
  int get playerID => _id;
  Dir get facing => _facing;

  bool get alive => _alive;
  bool get isMoving => _isMoving;

  List<Bomb> get getBombs => _bombs;
  List<Cell> get playerInitArea => _playerInitArea();
  List<Cell> get currCollidingCells => _collidingCells(_x, _y);
}
