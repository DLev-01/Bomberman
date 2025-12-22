import 'package:dart_project/controller.dart';
import 'package:dart_project/view.dart';
import 'package:dart_project/model/model.dart';
import 'package:dart_project/common.dart';

void main() {
  // Grid wallGrid = Grid([
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  // ], false);
  // Grid bombGrid = Grid([
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  //   "...............",
  // ], false);
  Grid wallGrid = Grid();
  Grid bombGrid = Grid();
  Player player = Player(48, 48);
  BomberModel model = BomberModel(wallGrid, bombGrid, player);
  BombermanView view = BombermanView();
  BomberController controller = BomberController(model, view);
  controller.start();
}
