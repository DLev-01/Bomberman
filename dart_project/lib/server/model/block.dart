import 'package:dart_project/server/model_common.dart';

abstract interface class Block {
  bool onEnter(Player player);
  bool canPlaceBomb();
  String get name;
}

class FloorBlock implements Block {
  FloorBlock();

  @override
  bool onEnter(Player player) => true;
  
  @override
  bool canPlaceBomb(){
    return true;
  }

  @override
  String get name => "Floor";
}

class HardBlock implements Block {
  HardBlock();

  @override
  bool onEnter(Player player) => false;

  @override
  bool canPlaceBomb(){
    return false;
  }

  @override
  String get name => "Hard";
}

class SoftBlock implements Block {
  SoftBlock();

  @override
  bool onEnter(Player player) => false;

  @override
  bool canPlaceBomb(){
    return false;
  }

  @override
  String get name => "Soft";
}
