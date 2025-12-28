import 'package:dart_project/common.dart';
import "dart:math";

abstract class Grid {
  late List<List<Block>> blocks;
  int gridRows;
  int gridCols;
  double tileSize;

  Grid(this.gridRows, this.gridCols, this.tileSize) {
    blocks = [];
    for (int i = 0; i < gridRows; i++) {
      List<Block> rowBlocks = [];
      for (int j = 0; j < gridCols; j++) {
        rowBlocks.add(FloorBlock());
      }
      blocks.add(rowBlocks);
    }
  }

  Block getBlockAt(int i, int j) {
    return blocks[i][j];
  }

  void generate();
}

class BaseGrid extends Grid {
  BaseGrid(super.gridRows, super.gridCols, super.tileSize);

  @override
  void generate() {
    placeHard();
    placeSoft();
  }

  void placeHard() {
    for (int i = 0; i < gridRows; i++) {
      for (int j = 0; j < gridCols; j++) {
        if (i == 0 || j == 0 || i == gridRows - 1 || j == gridCols - 1) {
          blocks[i][j] = HardBlock();
        } else if (i % 2 == 0 && j % 2 == 0) {
          blocks[i][j] = HardBlock();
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
        blocks[r][c] = SoftBlock();
        placed++;
      }
    }

    blocks[1][1] = FloorBlock();
    blocks[1][2] = FloorBlock();
    blocks[2][1] = FloorBlock();
  }

  int get rows => blocks.length;
  int get cols => blocks.first.length;
}
