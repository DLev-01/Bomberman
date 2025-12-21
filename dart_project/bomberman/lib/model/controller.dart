import './player.dart';
import './grid.dart';
import './model.dart';
import './view.dart';
import './block.dart';

abstract interface class ViewObserver {
  List<int> getPlayerGridPos();
  Block getBlockAt(int row, int col);
  void onPlace();
  void start();
  void onMove(String direction);
}

class BomberController implements ViewObserver {
  final BomberModel model;
  final BomberView view;

  BomberController(this.model, this.view);

  @override
  void start() {
    model.wallGrid.placeHard();
    model.wallGrid.placeSoft();
    view.start(this); // run flutter
  }

  @override
  void onMove(String direction) {
    if (direction == 'up') {
      model.player.moveUp(model.wallGrid, model.bombGrid);
    } else if (direction == 'down') {
      model.player.moveDown(model.wallGrid, model.bombGrid);
    } else if (direction == 'left') {
      model.player.moveLeft(model.wallGrid, model.bombGrid);
    } else if (direction == 'right') {
      model.player.moveRight(model.wallGrid, model.bombGrid);
    }
    model.update();
    view.state.refresh();
  }

  @override
  void onPlace() {
    model.player.placeBomb(model.wallGrid, model.bombGrid);
    model.update();
    view.state.refresh();
  }

  @override
  List<int> getPlayerGridPos() {
    return model.player.convertToGrid(model.player.x, model.player.y);
  }

  @override
  Block getBlockAt(int row, int col) {
    Block block = model.bombGrid.blocks[row][col];
    if (block is FloorBlock) {
      block = model.wallGrid.blocks[row][col];
    }
    return block;
  }
}
