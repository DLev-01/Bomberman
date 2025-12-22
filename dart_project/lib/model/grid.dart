import 'package:dart_project/constants.dart';
import 'package:dart_project/common.dart';
import "dart:math";

class Grid {
  late List<List<Block>> blocks;

  Grid() {
    blocks = [];
    for (int i = 0; i < gridRows; i++) {
      List<Block> rowBlocks = [];
      for (int j = 0; j < gridCols; j++) {
        rowBlocks.add(FloorBlock(i, j));
      }
      blocks.add(rowBlocks);
    }
  }

  void placeHard() {
    for (int i = 0; i < gridRows; i++) {
      for (int j = 0; j < gridCols; j++) {
        if (i == 0 || j == 0 || i == gridRows - 1 || j == gridCols - 1) {
          blocks[i][j] = HardBlock(i, j);
        } else if (i % 2 == 0 && j % 2 == 0) {
          blocks[i][j] = HardBlock(i, j);
        }
      }
    }
  }

  void placeSoft() {
    final count = Random().nextInt(gridCols * gridRows - 30) + 10;
    int placed = 0;

    while (placed < count) {
      int r = Random().nextInt(gridRows);
      int c = Random().nextInt(gridCols);

      if (blocks[r][c] is FloorBlock) {
        blocks[r][c] = SoftBlock(r, c);
        placed++;
      }
    }

    blocks[1][1] = FloorBlock(1, 1);
    blocks[1][2] = FloorBlock(1, 2);
    blocks[2][1] = FloorBlock(2, 1);
  }

  int get rows => blocks.length;
  int get cols => blocks.first.length;
}
