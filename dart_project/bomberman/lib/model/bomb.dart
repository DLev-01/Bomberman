import 'package:bomberman/common.dart';
import 'package:bomberman/model/block.dart';

import './grid.dart';

class Bomb implements Block {
  final int row;
  final int col;
  int timeDetonation = 2;

  Bomb(this.row, this.col);

  void explode(Grid wallGrid, Grid bombGrid) {
    _explodeCell(row, col, wallGrid, bombGrid);

    _explodeCell(row - 1, col, wallGrid, bombGrid);
    _explodeCell(row + 1, col, wallGrid, bombGrid);
    _explodeCell(row, col - 1, wallGrid, bombGrid);
    _explodeCell(row, col + 1, wallGrid, bombGrid);
  }

  void _explodeCell(int r, int c, Grid wallGrid, Grid bombGrid) {
    // if (r < 0 || c < 0 || r >= gridRows || c >= gridCols) return;

    if (wallGrid.blocks[r][c] is HardBlock) return;

    if (wallGrid.blocks[r][c] is SoftBlock) {
      wallGrid.blocks[r][c] = FloorBlock(r, c);
    }

    final b = bombGrid.blocks[r][c];
    if (b is Bomb) {
      b.timeDetonation = 0;
    }

    bombGrid.blocks[r][c] = Explosion(r, c);
  }
}

class Explosion implements Block {
  late final int row;
  late final int col;
  int timeLeft = 2;

  Explosion(this.row, this.col);
}
