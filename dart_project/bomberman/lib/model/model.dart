import './grid.dart';
import './player.dart';

class BomberModel {
  late Grid grid;
  late List<Player> players = [];

  BomberModel(this.grid, this.players);
}
