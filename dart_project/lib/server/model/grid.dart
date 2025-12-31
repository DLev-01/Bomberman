import 'package:dart_project/server/model_common.dart';

abstract class Grid {
  late List<List<Block>> _blocks;
  final int _gridRows;
  final int _gridCols;

  Grid(this._gridRows, this._gridCols) {
    _blocks = [];
    for (int i = 0; i < _gridRows; i++) {
      List<Block> rowBlocks = [];
      for (int j = 0; j < _gridCols; j++) {
        rowBlocks.add(FloorBlock());
      }
      _blocks.add(rowBlocks);
    }
  }

  Block getBlockAt(int i, int j) {
    return _blocks[i][j];
  }

  void setBlockAt(int i, int j, Block newBlock) {
    _blocks[i][j] = newBlock;
  }

  int get rows => _blocks.length;
  int get cols => _blocks.first.length;

  // abstract methods
  void generate();
}

class BaseGrid extends Grid {
  BaseGrid(super._gridRows, super._gridCols);

  @override
  void generate() {
    placeHard();
    placeSoft();
  }

  void placeHard() {
    for (int i = 0; i < _gridRows; i++) {
      for (int j = 0; j < _gridCols; j++) {
        if (i == 0 || j == 0 || i == _gridRows - 1 || j == _gridCols - 1) {
          _blocks[i][j] = HardBlock();
        } else if (i % 2 == 0 && j % 2 == 0) {
          _blocks[i][j] = HardBlock();
        }
      }
    }
  }

  void placeSoft() {
    final count = Random().nextInt(_gridCols * _gridRows - 30) + 10;
    int placed = 0;

    while (placed < count) {
      int r = Random().nextInt(_gridRows);
      int c = Random().nextInt(_gridCols);

      if (_blocks[r][c] is FloorBlock) {
        _blocks[r][c] = SoftBlock();
        placed++;
      }
    }
  }
}
