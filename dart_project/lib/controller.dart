import 'package:dart_project/constants.dart';
import 'package:dart_project/model/model.dart';
import 'package:dart_project/view.dart';
import 'package:dart_project/common.dart';
import 'package:dart_project/observer.dart';
import 'dart:async';

class BomberController implements ViewObserver {
  final BomberModel model;
  final BombermanView view;
  Timer? _gameTimer;
  BomberController(this.model, this.view);

  @override
  void start() {
    model.wallGrid.generate();
    view.addObserver(this);
    view.start(); // run flutter

    _startGameLoop();
  }

  @override
  void onMove(Dir direction) {
    if (model.gameOver) return;

    model.player.move(model.wallGrid, model.bombGrid, direction);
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
  void onPlace() {
    if (model.gameOver) return;
    if (model.player.placeBomb(model.bombGrid)) {
      view.drawBomb(
        model.player.posX ~/ tileSize,
        model.player.posY ~/ tileSize,
        'bomb1.png',
      );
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

  void _startGameLoop() {
    _gameTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _update(),
    );
  }

  void _update() {
    if (model.gameOver) {
      print("GAMEOVER!!!!");
      return;
    }
    List<String> bombs = ['bomb1.png', 'bomb2.png', 'bomb3.png'];
    model.updateObjects();
    for (Bomb bomb in model.player.bombs) {
      view.addTile(bomb.row, bomb.col, 'floor_block.png');
      view.drawBomb(bomb.row, bomb.col, bombs[bomb.frame]);
    }
  }
}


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
