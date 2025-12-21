import "dart:math";
import "./block.dart";
import "../common.dart";
import './bomb.dart';

class Grid {
  late List<List<Block>> blocks;

  Grid() {
    blocks = [];
    for (int i = 0; i < gridRows; i++) {
      for (int j = 0; j < gridCols; j++) {
        FloorBlock(i, j);
      }
    }
  }

  void placeHard(Grid g) {
    for (int i = 0; i < gridRows; i++) {
      for (int j = 0; j < gridCols; j++) {
        if (i == 0 || j == 0 || i == gridRows - 1 || j == gridCols - 1) {
          g.blocks[i][j] = HardBlock(i, j);
        } else if (i % 2 == 0 && j % 2 == 0) {
          g.blocks[i][j] = HardBlock(i, j);
        }
      }
    }
  }

  void placeSoft(Grid g) {
    final count = Random().nextInt(gridRows * gridCols - 30) + 10;
    int placed = 0;

    while (placed < count) {
      int r = Random().nextInt(gridRows);
      int c = Random().nextInt(gridCols);

      if (g.blocks[r][c] is HardBlock) {
        g.blocks[r][c] = SoftBlock(r, c);
        placed++;
      }
    }
  }
}
