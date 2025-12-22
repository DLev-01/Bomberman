import 'package:dart_project/model/model.dart';
import 'package:dart_project/view.dart';
import 'package:dart_project/common.dart';
import 'package:dart_project/observer.dart';

class BomberController implements ViewObserver {
  final BomberModel model;
  final BombermanView view;

  BomberController(this.model, this.view);

  @override
  void start() {
    model.wallGrid.placeHard();
    model.wallGrid.placeSoft();
    view.addObserver(this);
    view.start(); // run flutter
  }

  @override
  void onMove(Dir direction) {
    if (model.gameOver) return;

    switch (direction) {
      case Dir.up:
        model.player.moveUp(model.wallGrid, model.bombGrid);
        break;
      case Dir.left:
        model.player.moveLeft(model.wallGrid, model.bombGrid);
        break;
      case Dir.down:
        model.player.moveDown(model.wallGrid, model.bombGrid);
        break;
      case Dir.right:
        model.player.moveRight(model.wallGrid, model.bombGrid);
        break;
    }

    print("Pos:");
    print([model.player.posX, model.player.posY]);
    view.updatePlayer(model.player.posX, model.player.posY, model.player.img);
  }

  @override
  void onStop() {
    if (model.gameOver) return;
    model.player.stopPlayer();
    view.updatePlayer(model.player.posX, model.player.posY, model.player.img);
  }

  @override
  void initGrid() {
    for (int i = 0; i < model.gridRows; i++) {
      for (int j = 0; j < model.gridCols; j++) {
        Block block = getBlockAt(i, j);
        if (block is FloorBlock) {
          view.addTile(i, j, 'floor_block.png');
        } else if (block is HardBlock) {
          view.addTile(i, j, 'hard_block.png');
        } else if (block is SoftBlock) {
          view.addTile(i, j, 's_block.png');
        }
      }
    }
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
  // @override
  // void onPlace() {
  //   if (model.gameOver || model.bombActive) return;

  //   model.player.placeBomb(model.bombGrid);
  //   model.bombActive = true;
  //   view.state.refresh();
  // }

  // @override
  // void update() {
  //   model.update();
  //   view.state.refresh();
  // }

  // @override
  // List<int> getPlayerGridPos() {
  //   return model.player.convertToGrid(model.player.x, model.player.y);
  // }


// }
