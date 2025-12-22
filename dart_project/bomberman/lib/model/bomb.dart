import 'package:bomberman/common.dart';
import 'package:bomberman/model/block.dart';

import './grid.dart';

class Bomb implements Block {
  final int row;
  final int col;
  int timeDetonation = 2;
  int radius = 3;

  Bomb(this.row, this.col);

  void explode(Grid wallGrid, Grid bombGrid) {
    explodeCell(row, col, wallGrid, bombGrid);

    for (int i = 1; i <= radius; i++) {
      int r = row - i;
      if (r < 0) break;
      if (!explodeCell(r, col, wallGrid, bombGrid)) break;
    }

    for (int i = 1; i <= radius; i++) {
      int r = row + i;
      if (r >= gridRows) break;
      if (!explodeCell(r, col, wallGrid, bombGrid)) break;
    }

    for (int i = 1; i <= radius; i++) {
      int c = col - i;
      if (c < 0) break;
      if (!explodeCell(row, c, wallGrid, bombGrid)) break;
    }

    for (int i = 1; i <= radius; i++) {
      int c = col + i;
      if (c >= gridCols) break;
      if (!explodeCell(row, c, wallGrid, bombGrid)) break;
    }

  }

  bool explodeCell(int r, int c, Grid wallGrid, Grid bombGrid) {
    if (wallGrid.blocks[r][c] is HardBlock) return false;

    if (wallGrid.blocks[r][c] is SoftBlock) {
      wallGrid.blocks[r][c] = FloorBlock(r, c);
    }

    final b = bombGrid.blocks[r][c];
    if (b is Bomb) {
      b.timeDetonation = 0;
    }

    bombGrid.blocks[r][c] = Explosion(r, c);
    return true;
  }
}

class Explosion implements Block {
  late final int row;
  late final int col;
  int timeLeft = 2;

  Explosion(this.row, this.col);
}
