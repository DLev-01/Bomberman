import 'package:dart_project/constants.dart';
import 'package:dart_project/controller.dart';
import 'package:dart_project/model/powerup.dart';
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
  Grid wallGrid = BaseGrid(gridRows, gridCols);
  Grid bombGrid = BaseGrid(gridRows, gridCols);
  Player player = Player(48, 48, 0.618);
  List<PowerupCreator> powerups = [
    () => FireUp(), 
    () => BombUp(), 
    () => SpeedUp()];
  BomberModel model = BomberModel(wallGrid, bombGrid, player, powerups);
  BombermanView view = BombermanView();
  BomberController controller = BomberController(model, view);
  controller.start();
}
