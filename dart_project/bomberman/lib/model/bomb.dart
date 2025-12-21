import 'package:bomberman/common.dart';
import 'package:bomberman/model/block.dart';

import './grid.dart';

class Bomb implements Block {
  late final int row;
  late final int col;
  int timeDetonation = 3;
  int radius = 3;

  Bomb(this.row, this.col);

  void explode(Grid g, Grid bg) {
    bg.blocks[row][col] = FloorBlock(row, col);
    for (int i = row; i < row + radius; i++) {
      if (i < gridRows) {
        if (g.blocks[i][col] is HardBlock) {
          break;
        }
        if (g.blocks[i][col] is SoftBlock) {
          g.blocks[i][col] = FloorBlock(i, col);
        }
      }
    }

    for (int i = row - radius; i < row; i++) {
      if (i >= 0) {
        if (g.blocks[i][col] is HardBlock) {
          break;
        }

        if (g.blocks[i][col] is SoftBlock) {
          g.blocks[i][col] = FloorBlock(i, col);
        }
      }
    }

    for (int i = col; i < col + radius; i++) {
      if (i < gridCols) {
        if (g.blocks[row][i] is HardBlock) {
          break;
        }
        if (g.blocks[row][i] is SoftBlock) {
          g.blocks[row][i] = FloorBlock(row, i);
        }
      }
    }

    for (int i = col - radius; i < col; i++) {
      if (i >= 0) {
        if (g.blocks[row][i] is HardBlock) {
          break;
        }
        if (g.blocks[row][i] is SoftBlock) {
          g.blocks[row][i] = FloorBlock(row, i);
        }
      }
    }
  }
}
