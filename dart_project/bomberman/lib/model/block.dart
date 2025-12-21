abstract interface class Block {
  void explode();
}

class FloorBlock implements Block {
  late final int row;
  late final int col;

  FloorBlock(this.row, this.col);

  @override
  void explode() {
    return;
  }
}

class HardBlock implements Block {
  late final int row;
  late final int col;

  HardBlock(this.row, this.col);

  @override
  void explode() {
    return;
  }
}

class SoftBlock implements Block {
  late final int row;
  late final int col;

  SoftBlock(this.row, this.col);

  @override
  void explode() {
    return;
  }
}
