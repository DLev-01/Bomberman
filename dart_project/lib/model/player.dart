import 'package:dart_project/constants.dart';
import 'package:dart_project/common.dart';

class Player {
  late double x;
  late double y;
  double v;
  bool alive = true;

  int bombLimit = 1;
  int bombPlaced = 0;
  int bombRadius = 1;
  List<Bomb> bombsToExplode = [];
  List<Bomb> bombs = [];

  String spriteImg = 'p1_front1.png';
  int animationIndex = 0;
  Dir lastDir = Dir.up;
  int ticks = 0;

  Player(this.x, this.y, this.v);

  List<int> convertToGrid(double dx, double dy) {
    List<int> gridPos = [];
    gridPos.add((dx / tileSize).floor());
    gridPos.add((dy / tileSize).floor());
    return gridPos;
  }

  bool canMove(double dx, double dy, Grid g) {
    final points = [
      [dx, dy],
      [dx + 8, dy],
      [dx, dy + 8],
      [dx, dy - 8],
      [dx - 8, dy],
      [dx + 8, dy - 8],
      [dx - 8, dy + 8],
    ];

    for (var p in points) {
      List<int> pos = convertToGrid(p[0], p[1]);
      int r = pos[0];
      int c = pos[1];
      Block curBlock = g.blocks[r][c];
      if (!curBlock.onEnter(this)) return false;
    }
    return true;
  }

  void move(Grid g, Grid bg, Dir dir) {
    switch (dir) {
      case Dir.up:
        if (canMove(x - v, y, g) && canMove(x - v, y, bg)) x -= v;
        break;
      case Dir.left:
        if (canMove(x, y - v, g) && canMove(x, y - v, bg)) y -= v;
        break;
      case Dir.down:
        if (canMove(x + v, y, g) && canMove(x + v, y, bg)) x += v;
        break;
      case Dir.right:
        if (canMove(x, y + v, g) && canMove(x, y + v, bg)) y += v;
        break;
    }

    updateSprite(dir);
    updateBombCollision();
  }

  void updateSprite(Dir currDir) {
    if (currDir != lastDir) {
      lastDir = currDir;
      animationIndex = 0;
    }
    if (ticks == 64) {
      ticks = 0;
      animationIndex = 1 > (animationIndex + 1) % 3
          ? 1
          : (animationIndex + 1) % 3;
    }
    spriteImg = getSpriteImg(currDir, animationIndex);
    ticks += 1;
  }

  String getSpriteImg(Dir currDir, int index) {
    switch (currDir) {
      case Dir.up:
        return playerAnimationFrames['p1']!['back']![animationIndex];
      case Dir.down:
        return playerAnimationFrames['p1']!['front']![animationIndex];

      case Dir.left:
        return playerAnimationFrames['p1']!['left']![animationIndex];

      case Dir.right:
        return playerAnimationFrames['p1']!['right']![animationIndex];
    }
  }

  void stopPlayer() {
    switch (lastDir) {
      case Dir.up:
        spriteImg = playerAnimationFrames['p1']!['back']![0];
        break;
      case Dir.down:
        spriteImg = playerAnimationFrames['p1']!['front']![0];
        break;
      case Dir.left:
        spriteImg = playerAnimationFrames['p1']!['left']![0];
        break;
      case Dir.right:
        spriteImg = playerAnimationFrames['p1']!['right']![0];
        break;
    }
  }

  bool placeBomb(Grid bg) {
    List<int> pos = convertToGrid(x, y);
    int r = pos[0], c = pos[1];
    Bomb bomb = NormalBomb(r, c, bombRadius);

    if (bombPlaced < bombLimit && bg.blocks[r][c] is FloorBlock) {
      bg.blocks[r][c] = bomb;
      bombs.add(bomb);
      bombPlaced++;
      return true;
    }
    return false;
  }

  void updateBombCollision() {
    for (Bomb bomb in bombs) {
      if (!isBombColliding(bomb)) {
        // print(['bomb', bomb.row, bomb.col, x, y]);
        // bomb.setCollision();
      }
    }
  }

  bool isBombColliding(Bomb bomb) {
    return (bomb.row * tileSize * 2 <= x &&
            x < (bomb.row + 1) * tileSize * 2) &&
        (bomb.col * tileSize * 2 <= y && y < (bomb.col + 1) * tileSize * 2);
  }

  void die() {
    alive = false;
  }

  double get posX => x;
  double get posY => y;
  String get img => spriteImg;
  List<Bomb> get getBombs => bombs;
}
