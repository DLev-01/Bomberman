import 'package:dart_project/server/model_common.dart';

class Player {
  late double _x;
  late double _y;
  final double _hitbox = 20;
  final double rightOffset = 5;

  double v;
  bool _alive = true;

  int bombLimit = 1;
  int bombPlaced = 0;
  int bombRadius = 1;
  List<Bomb> bombsToExplode = [];
  final List<Bomb> _bombs = [];

  int _frameIndex = 0;
  Dir _facing = Dir.up;
  int _ticks = 0;

  Player(this._x, this._y, this.v);

  bool _canMove(double dx, double dy, Grid g) {
    print(
      "BASE POSITION IS: ($dx, $dy) => (${(dx ~/ tileSize)}, ${(dy ~/ tileSize).toInt})",
    );
    for (Pair p in _collidingCells(dx, dy)) {
      Block currBlock = g.getBlockAt(p.first, p.second);
      if (!currBlock.onEnter(this)) {
        print("COLLIDING WITH ${currBlock.name} at (${p.first}, ${p.second})");
        return false;
      } else {
        print(
          "NOT COLLIDING WITH ${currBlock.name} at (${p.first}, ${p.second})",
        );
      }
    }

    return true;
  }

  List<Pair> _collidingCells(double dx, double dy) {
    double delta = _hitbox / 2;
    Pair tbHitbox = convertToGrid(dx - delta, dx + delta);
    Pair lrHitbox = convertToGrid(dy - delta, dy + (delta - rightOffset));

    int startRow = tbHitbox.first;
    int endRow = tbHitbox.second;
    int startCol = lrHitbox.first;
    int endCol = lrHitbox.second;

    List<Pair> ret = [];

    for (int r = max(0, startRow); r <= min(endRow, gridRows - 1); r++) {
      for (int c = max(0, startCol); c <= min(endCol, gridCols - 1); c++) {
        ret.add(Pair(r, c));
      }
    }

    return ret;
  }

  List<Pair> _playerInitArea() {
    Pair pos = convertToGrid(_x, _y);

    List<Pair> ret = [];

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
        ret.add(Pair(r, c));
      }
    }

    return ret;
  }

  void move(Grid g, Grid bg, Dir dir) {
    switch (dir) {
      case Dir.up:
        if (_canMove(_x - v, _y, g) && _canMove(_x - v, _y, bg)) _x -= v;
        break;
      case Dir.left:
        if (_canMove(_x, _y - v, g) && _canMove(_x, _y - v, bg)) _y -= v;
        break;
      case Dir.down:
        if (_canMove(_x + v, _y, g) && _canMove(_x + v, _y, bg)) _x += v;
        break;
      case Dir.right:
        if (_canMove(_x, _y + v, g) && _canMove(_x, _y + v, bg)) _y += v;
        break;
    }

    _updateCharFrame(dir);
    _updateBombCollision();
  }

  void _updateCharFrame(Dir currDir) {
    if (currDir != _facing) {
      _facing = currDir;
      _frameIndex = 0;
    }
    if (_ticks == 50) {
      _ticks = 0;
      _frameIndex = 1 > (_frameIndex + 1) % 3 ? 1 : (_frameIndex + 1) % 3;
    }
    _ticks += 1;
  }

  void stopPlayer() {
    _frameIndex = 0;
  }

  bool placeBomb(Grid bg) {
    Pair pos = convertToGrid(_x, _y);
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
    for (Pair p in _collidingCells(_x, _y)) {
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

  double get posX => _x;
  double get posY => _y;
  int get frame => _frameIndex;
  Dir get facing => _facing;
  List<Bomb> get getBombs => _bombs;
  bool get alive => _alive;
  List<Pair> get playerInitArea => _playerInitArea();
  List<Pair> get currCollidingCells => _collidingCells(_x, _y);
}
