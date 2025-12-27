import 'package:dart_project/common.dart';

abstract interface class Block {
  bool onEnter(Player player);
}

class FloorBlock implements Block {
  FloorBlock();

  @override
  bool onEnter(Player player) => true;
}

class HardBlock implements Block {
  HardBlock();

  @override
  bool onEnter(Player player) => false;
}

class SoftBlock implements Block {
  SoftBlock();

  @override
  bool onEnter(Player player) => false;
}
