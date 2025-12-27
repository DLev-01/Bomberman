import 'package:dart_project/constants.dart';
import 'package:dart_project/server/model/model.dart';
import 'package:dart_project/view.dart';
import 'package:dart_project/common.dart';
import 'package:dart_project/observer.dart';
import 'dart:async';

class BomberController implements ViewObserver {
  final BomberModel _model;
  final BombermanView _view;
  Timer? _gameTimer;
  BomberController(this._model, this._view);

  @override
  void start() {
    _model.wallGrid.generate();
    _view.addObserver(this);
    _view.start(); // run flutter

    _startGameLoop();
  }

  @override
  void onMove(Dir direction) {
    if (_model.isGameDone) return;


    for (Player player in _model.players) {
      player.move(_model.wallGrid, _model.bombGrid, direction);
      _view.updatePlayer(
        player.posX,
        player.posY,
        player.img,
      );
    }
  }

  @override
  void onStop() {
    if (_model.isGameDone) return;

    for (Player player in _model.players) {
      player.stopPlayer();
      _view.updatePlayer(
        player.posX,
        player.posY,
        player.img,
      );
    }
  }

  @override
  void initGrid() {
    for (int i = 0; i < _model.gridRows; i++) {
      for (int j = 0; j < _model.gridCols; j++) {
        addMainGridBlock(i, j);
      }
    }
  }

  @override
  void onPlace() {
    if (_model.isGameDone) return;
    for (Player player in _model.players) {
      if (player.placeBomb(_model.bombGrid)) {
        _view.addBomb(
          player.posX ~/ tileSize,
          player.posY ~/ tileSize,
        );
      }
    }
  }

  @override
  Block getBlockAt(int row, int col) {
    Block block = _model.bombGrid.blocks[row][col];
    if (block is FloorBlock) {
      block = _model.wallGrid.blocks[row][col];
    }
    return block;
  }

  void addMainGridBlock(int i, int j) {
    Block block = _model.wallGrid.getBlockAt(i, j);
    if (block is FloorBlock) {
      _view.addFloorBlock(i, j);
    } else if (block is SoftBlock) {
      _view.addSoftBlock(i, j);
    } else if (block is HardBlock) {
      _view.addHardBlock(i, j);
    }
  }

  void _startGameLoop() {
    _gameTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _update(),
    );
  }

  // controller only functions
  void _update() {
    if (_model.isGameDone) {
      print("GAMEOVER!!!!");
      return;
    }
    List<String> bombs = ['bomb1.png', 'bomb2.png', 'bomb3.png'];
    _model.updateObjects();

    for (int i = 0; i < _model.bombGrid.gridRows; i++) {
      for (int j = 0; j < _model.bombGrid.gridCols; j++) {
        Block block = _model.bombGrid.getBlockAt(i, j);
        if (block is Bomb) {
          _view.addFloorBlock(i, j);
          _view.addBomb(i, j);
        } else if (block is Explosion) {
          _view.drawExplosion(i, j);
        }
      }
    }

    print("GRID BLOCKS:");
    for (int i = 0; i < _model.bombGrid.gridRows; i++) {
      List<String> row = [];
      for (int j = 0; j < _model.bombGrid.gridCols; j++) {
        Block block = _model.bombGrid.getBlockAt(i, j);
        if (block is Bomb) {
          row.add("Bomb");
        } else if (block is Explosion) {
          row.add("Explosion");
        } else {
          row.add("Floor");
        }
      }
      print(row);
    }
  }
}


  // @override
  // void update() {
  //   _model.update();
  //   view.state.refresh();
  // }

  // @override
  // List<int> getPlayerGridPos() {
  //   return _model.player.convertToGrid(model.player.x, model.player.y);
  // }


// }
