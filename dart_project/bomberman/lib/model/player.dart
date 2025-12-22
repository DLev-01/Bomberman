import 'package:bomberman/model/block.dart';
import 'package:bomberman/model/bomb.dart';

import './grid.dart';
import "../common.dart";

class Player {
  late double x;
  late double y;
  double vx = 32;
  double vy = 32;
  bool alive = true;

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
      [dx + tileSize - 1, dy],
      [dx, dy + tileSize - 1],
      [dx + tileSize - 1, dy + tileSize - 1],
    ];

    for (var p in points) {
      List<int> pos = convertToGrid(p[0], p[1]);
      int r = pos[0];
      int c = pos[1];
      Block curBlock = g.blocks[r][c];
      if (curBlock is Explosion) {
        die();
      }
      if (curBlock is! FloorBlock) return false;
    }
    return true;
  }
  

  void moveRight(Grid g, Grid bg) {
    if (canMove(x, y + vy, g) && canMove(x, y + vy, bg)) {
      y += vy;
    }
  }

  void moveLeft(Grid g, Grid bg) {
    if (canMove(x, y - vy, g) && canMove(x, y - vy, bg)) {
      y -= vy;
    }
  }

  void moveUp(Grid g, Grid bg) {
    if (canMove(x - vx, y, g) && canMove(x - vx, y, bg)) {
      x -= vx;
    }
  }

  void moveDown(Grid g, Grid bg) {
    if (canMove(x + vx, y, g) && canMove(x + vx, y, bg)) {
      x += vx;
    }
  }

  void placeBomb(Grid bg) {
    List<int> pos = convertToGrid(x, y);
    int r = pos[0], c = pos[1];
    bg.blocks[r][c] = Bomb(r, c);
  }

  void die() {
    alive = false;
  }
}
