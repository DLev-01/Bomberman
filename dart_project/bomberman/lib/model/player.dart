import 'package:bomberman/model/block.dart';
import 'package:bomberman/model/bomb.dart';

import './grid.dart';
import "../common.dart";

class Player {
  late double x;
  late double y;
  double vx = 16;
  double vy = 16;
  bool alive = true;

  Player(this.x, this.y);

  List<int> convertToGrid(double dx, double dy) {
    List<int> gridPos = [];
    gridPos.add((dx / tileSize).floor());
    gridPos.add((dy / tileSize).floor());
    return gridPos;
  }

  bool canMove(double dx, double dy, Grid g) {
    List<int> pos = convertToGrid(dx, dy);
    int r = pos[0];
    int c = pos[1];
    return alive && (g.blocks[r][c] is FloorBlock);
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

  void placeBomb(Grid bg, Grid g) {
    List<int> pos = convertToGrid(x, y);
    int r = pos[0], c = pos[1];
    bg.blocks[r][c] = Bomb(r, c);
  }
}
