import 'package:dart_project/server/model_common.dart';

abstract interface class Block {
  bool onEnter(Player player);
  String get name;
}

class FloorBlock implements Block {
  FloorBlock();

  @override
  bool onEnter(Player player) => true;
  @override
  String get name => "Floor";
}

class HardBlock implements Block {
  HardBlock();

  @override
  bool onEnter(Player player) => false;
  @override
  String get name => "Hard";
}

class SoftBlock implements Block {
  int _frame = 0;
  SoftBlock();

  @override
  bool onEnter(Player player) => false;
  @override
  String get name => "Soft";
  int get frame => _frame;
}
