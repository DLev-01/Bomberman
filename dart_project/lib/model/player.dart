import 'package:dart_project/constants.dart';
import 'package:dart_project/common.dart';

class Player {
  late double x;
  late double y;
  double v = 0.618;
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

  Player(this.x, this.y);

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

    // if (!(0 <= dx && dx < gridRows * tileSize) ||
    //     !(0 <= dy && dy < gridCols * tileSize)) {
    //   return false;
    // }
    for (var p in points) {
      List<int> pos = convertToGrid(p[0], p[1]);
      int r = pos[0];
      int c = pos[1];
      Block curBlock = g.blocks[r][c];
      if (!curBlock.onEnter(this)){
        return false;
      }
    }
    return true;
  }

  void moveRight(Grid g, Grid bg) {
    if (canMove(x, y + v, g) && canMove(x, y + v, bg)) {
      y += v;
      updateSprite(Dir.right);
    }
  }

  void moveLeft(Grid g, Grid bg) {
    if (canMove(x, y - v, g) && canMove(x, y - v, bg)) {
      y -= v;
      updateSprite(Dir.left);
    }
  }

  void moveUp(Grid g, Grid bg) {
    if (canMove(x - v, y, g) && canMove(x - v, y, bg)) {
      x -= v;
      updateSprite(Dir.up);
    }
  }

  void moveDown(Grid g, Grid bg) {
    if (canMove(x + v, y, g) && canMove(x + v, y, bg)) {
      x += v;
      updateSprite(Dir.down);
    }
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
        return animationFrames['p1']!['back']![animationIndex];
      case Dir.down:
        return animationFrames['p1']!['front']![animationIndex];

      case Dir.left:
        return animationFrames['p1']!['left']![animationIndex];

      case Dir.right:
        return animationFrames['p1']!['right']![animationIndex];
    }
  }

  void stopPlayer() {
    switch (lastDir) {
      case Dir.up:
        spriteImg = animationFrames['p1']!['back']![0];
        break;
      case Dir.down:
        spriteImg = animationFrames['p1']!['front']![0];
        break;
      case Dir.left:
        spriteImg = animationFrames['p1']!['left']![0];
        break;
      case Dir.right:
        spriteImg = animationFrames['p1']!['right']![0];
        break;
    }
  }

  void placeBomb(Grid bg) {
    List<int> pos = convertToGrid(x, y);
    int r = pos[0], c = pos[1];
    Bomb bomb = NormalBomb(r,c, bombRadius);
    if (bombPlaced<bombLimit){
      bg.blocks[r][c] = bomb;
      bombs.add(bomb);
      bombPlaced++;
    }
  }

  void die() {
    alive = false;
  }

  double get posX => x;
  double get posY => y;
  String get img => spriteImg;
}
