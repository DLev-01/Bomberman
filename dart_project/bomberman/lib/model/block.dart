abstract interface class Block {}

class FloorBlock implements Block {
  late final int row;
  late final int col;

  FloorBlock(this.row, this.col);
}

class HardBlock implements Block {
  late final int row;
  late final int col;

  HardBlock(this.row, this.col);
}

class SoftBlock implements Block {
  late final int row;
  late final int col;

  SoftBlock(this.row, this.col);
}
