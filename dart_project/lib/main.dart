import 'package:dart_project/constants.dart';
import 'package:dart_project/controller.dart';
import 'package:dart_project/server/model/powerup.dart';
import 'package:dart_project/view.dart';
import 'package:dart_project/server/model/model.dart';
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
  Player player1 = Player(48, 48, 0.618);
  Player player2 = Player(48, 48, 0.618);;
  for (int i = 0; i<wallGrid.gridRows; i++){
    for (int j = 0; j<wallGrid.gridCols; j++) {
      if (wallGrid.blocks[i][j] is FloorBlock){
        player2 = Player(i*48, j*48, 0.618);
        break;
      }
    }
  }
  List<Player> players = [player1];
  List<PowerupCreator> powerups = [
    () => FireUp(), 
    () => BombUp(), 
    () => SpeedUp()];
  BomberModel model = BomberModel(wallGrid, bombGrid, players, powerups);
  BombermanView view = BombermanView();
  BomberController controller = BomberController(model, view);
  controller.start();
}
