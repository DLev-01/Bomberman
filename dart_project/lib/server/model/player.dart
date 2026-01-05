import 'package:dart_project/server/model_common.dart';

class Player {
  late int _x;
  late int _y;
  late final int _id;

  int _targetX = -1;
  int _targetY = -1;

  int _hp = 1;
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

  bool _canMove(int dRow, int dCol, Grid g) {
    // print(
    //   "PLAYER $_id is trying to move to: ($dRow, $dCol) => (${(dRow ~/ tileSize)}, ${(dCol ~/ tileSize)})",
    // );

    for (Cell p in _collidingCells(dRow, dCol)) {
      Block currBlock = g.getBlockAt(p.first, p.second);
      // print([p.first, p.second, currBlock.name]);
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
  List<Cell> _collidingCells(int dRow, int dCol) {
    int bottomHitBox = (dRow + (tileSize - 2)) ~/ tileSize;
    int rightHitBox = (dCol + (tileSize - 3)) ~/ tileSize;

    Cell top = Cell(x: (dRow + 2) ~/ tileSize, y: (dCol + 3) ~/ tileSize);
    Cell right = Cell(x: (dRow + 2) ~/ tileSize, y: rightHitBox);
    Cell bottom = Cell(x: bottomHitBox, y: (dCol + 3) ~/ tileSize);
    Cell bottomRight = Cell(x: bottomHitBox, y: rightHitBox);

    List<Cell> ret = [top, right, bottom, bottomRight];
    return ret;
  }

  List<Cell> _playerInitArea() {
    Cell pos = Cell(x: _x ~/ tileSize, y: _y ~/ tileSize);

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
        ret.add(Cell(x: r, y: c));
      }
    }

    return ret;
  }

  void move(Grid g, Grid bg, Dir dir) {
    // print(
    //   "PLAYER $_id's BASE POSITION IS: ($_x, $_y) => (${(_x ~/ tileSize)}, ${(_y ~/ tileSize)})",
    // );
    switch (dir) {
      case Dir.north:
        if (_canMove(_x - v, _y, g) && _canMove(_x - v, _y, bg)) {
          _targetX = _x - v;
        }
        break;
      case Dir.west:
        if (_canMove(_x, _y - v, g) && _canMove(_x, _y - v, bg)) {
          _targetY = _y - v;
        }
        break;
      case Dir.south:
        if (_canMove(_x + v, _y, g) && _canMove(_x + v, _y, bg)) {
          _targetX = _x + v;
        }
        break;
      case Dir.east:
        if (_canMove(_x, _y + v, g) && _canMove(_x, _y + v, bg)) {
          _targetY = _y + v;
        }
        break;
    }

    _facing = dir;
  }

  void updatePlayer() {
    if (_targetX == _x && _targetY == _y) {
      _isMoving = false;
    } else if (_targetX != -1 && _targetY != -1) {
      _x = _targetX;
      _y = _targetY;
      _updateBombCollision();
      _isMoving = true;
    }
  }

  bool placeBomb(Grid bg) {
    int r = (_x + 2 + (tileSize ~/ 2)) ~/ tileSize,
        c = (_y + 3 + (tileSize ~/ 2)) ~/ tileSize;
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
    _hp--;
    if (_hp <= 0){
      _alive = false;
      return;
    }
  }

  void removeBomb(Bomb bomb) {
    _bombs.remove(bomb);
  }

  int get posX => _x;
  int get posY => _y;
  int get targetX => _x;
  int get targetY => _y;
  int get playerID => _id;
  Dir get facing => _facing;

  bool get alive => _alive;
  bool get isMoving => _isMoving;

  List<Bomb> get getBombs => _bombs;
  List<Cell> get playerInitArea => _playerInitArea();
  List<Cell> get currCollidingCells => _collidingCells(_x, _y);
}
