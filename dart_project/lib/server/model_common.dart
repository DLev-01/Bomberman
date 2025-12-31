library;

export 'package:dart_project/server/model/block.dart';
export 'package:dart_project/server/model/bomb.dart';
export 'package:dart_project/server/model/grid.dart';
export 'package:dart_project/server/model/player.dart';
export 'package:dart_project/server/model/powerup.dart';
export 'package:dart_project/common_types.dart';
export 'package:dart_project/constants.dart';
export 'dart:math';

import 'package:dart_project/constants.dart';

class Pair {
  final int _x;
  final int _y;
  Pair(this._x, this._y);

  int get first => _x;
  int get second => _y;
}

Pair convertToGrid(double dx, double dy) {
  return Pair((dx / tileSize).floor(), (dy / tileSize).floor());
}
