import 'package:bomberman/model/block.dart';
import 'package:bomberman/model/bomb.dart';

import './grid.dart';
import "../common.dart";

abstract class Player {
  late double x;
  late double y;
  double vx = 0.5;
  double vy = 0.5;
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

  void moveDown(Grid g) {
    if (canMove(x, y + vy, g)) {
      y += vy;
    }
  }

  void moveUp(Grid g) {
    if (canMove(x, y - vy, g)) {
      y -= vy;
    }
  }

  void moveLeft(Grid g) {
    if (canMove(x - vx, y, g)) {
      x -= vx;
    }
  }

  void moveRight(Grid g) {
    if (canMove(x + vx, y, g)) {
      x += vx;
    }
  }

  void placeBomb(Grid bg, Grid g) {
    List<int> pos = convertToGrid(x, y);
    int r = pos[0], c = pos[1];
    g.blocks[r][c] = SoftBlock(r, c);
    bg.blocks[r][c] = Bomb(r, c);
  }
}
