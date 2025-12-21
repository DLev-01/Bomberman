import './model/controller.dart';
import './model/model.dart';
import './model/view.dart';
import './model/grid.dart';
import './model/player.dart';

void main() {
  Grid wallGrid = Grid();
  Grid bombGrid = Grid();
  Player player = Player(32, 32);
  BomberModel model = BomberModel(wallGrid, bombGrid, player);
  BomberView view = BomberView();
  BomberController controller = BomberController(model, view);
  controller.start();
}
