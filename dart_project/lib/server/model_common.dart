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
import 'dart:math';

class Cell {
  late final int _x;
  late final int _y;
  Cell({required int x, required int y}) {
    _x = min(max(x, 0), gridRows - 1);
    _y = min(max(y, 0), gridCols - 1);
  }

  int get first => _x;
  int get second => _y;
}
