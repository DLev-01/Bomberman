import 'package:dart_project/constants.dart';
import 'package:dart_project/common.dart';

class Player {
  late double _x;
  late double _y;
  final double _xHitbox = 18;
  final double _yHitbox = 36;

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

  List<int> convertToGrid(double dx, double dy) {
    List<int> gridPos = [];
    gridPos.add((dx / tileSize).floor());
    gridPos.add((dy / tileSize).floor());
    return gridPos;
  }

  bool canMove(double dx, double dy, Grid g) {
    double hx = _xHitbox / 2;
    double hy = _yHitbox / 2;
    List<int> tbHitbox = convertToGrid(dx - hx, dx + hx);
    List<int> lrHitbox = convertToGrid(dy - hy, dy + hy);

    int startRow = tbHitbox[0];
    int endRow = tbHitbox[1];
    int startCol = lrHitbox[0];
    int endCol = lrHitbox[1];

    for (int r = startRow; r <= endRow; r++) {
      for (int c = startCol; c <= endCol; c++) {
        Block curBlock = g.blocks[r][c];
        if (!curBlock.onEnter(this)) {
          return false;
        }
      }
    }
    return true;
  }

  void move(Grid g, Grid bg, Dir dir) {
    switch (dir) {
      case Dir.up:
        if (canMove(_x - v, _y, g) && canMove(_x - v, _y, bg)) _x -= v;
        break;
      case Dir.left:
        if (canMove(_x, _y - v, g) && canMove(_x, _y - v, bg)) _y -= v;
        break;
      case Dir.down:
        if (canMove(_x + v, _y, g) && canMove(_x + v, _y, bg)) _x += v;
        break;
      case Dir.right:
        if (canMove(_x, _y + v, g) && canMove(_x, _y + v, bg)) _y += v;
        break;
    }

    updateCharFrame(dir);
    updateBombCollision();
  }

  void updateCharFrame(Dir currDir) {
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
    List<int> pos = convertToGrid(_x, _y);
    int r = pos[0], c = pos[1];
    Bomb bomb = NormalBomb(r, c, bombRadius);

    if (bombPlaced < bombLimit && bg.blocks[r][c] is FloorBlock) {
      bg.blocks[r][c] = bomb;
      _bombs.add(bomb);
      bombPlaced++;
      return true;
    }
    return false;
  }

  void updateBombCollision() {
    for (Bomb bomb in _bombs) {
      if (!isBombColliding(bomb)) {
        bomb.setCollision();
      }
    }
  }

  bool isBombColliding(Bomb bomb) {
    double hx = _xHitbox / 2;
    double hy = _yHitbox / 2;
    List<int> tbHitbox = convertToGrid(_x - hx, _x + hx);
    List<int> lrHitbox = convertToGrid(_y - hy, _y + hy);

    int startRow = tbHitbox[0];
    int endRow = tbHitbox[1];
    int startCol = lrHitbox[0];
    int endCol = lrHitbox[1];

    for (int r = startRow; r <= endRow; r++) {
      for (int c = startCol; c <= endCol; c++) {
        if (bomb.row == r && bomb.col == c) {
          return true;
        }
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
}
