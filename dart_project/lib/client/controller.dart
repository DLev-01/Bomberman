import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';
import 'package:dart_project/constants.dart';
import 'package:dart_project/common_types.dart';
import 'package:dart_project/client/view.dart';
import 'package:dart_project/client/observer.dart';

String getPlayerSpriteOrientation(Dir dir) {
  switch (dir) {
    case Dir.north:
      return 'back';
    case Dir.south:
      return 'front';
    case Dir.west:
      return 'left';
    case Dir.east:
      return 'right';
  }
}

class BomberController implements ViewObserver {
  final BombermanView _view;
  final WebSocketChannel _socket;

  BomberController(this._view, this._socket);

  // last snapshots
  List<Map<String, dynamic>> _lastBombs = [];
  List<Map<String, dynamic>> _lastExplosions = [];
  List<Map<String, dynamic>> _lastPlayers = [];

  @override
  void start() async {
    _view.addObserver(this);
    await _view.start();
    _socket.stream.listen(_onServerMessage);
  }

  @override
  void initGrid() {
    // RENDER MENU SCREEN HERE (IF EVER)
    for (int r = 0; r < gridRows; r++) {
      for (int c = 0; c < gridCols; c++) {
        _view.addFloorBlock(r, c);
      }
    }
  }

  void _onServerMessage(dynamic message) {
    final data = jsonDecode(message);
    final grid = data['grid'];
    final players = data['players'];
    final explosions = data['explosions'];
    final bombs = data['bombs'];
    final gameTicks = data['timer'];

    final objects = grid['obj'];
    for (int row = 0; row < grid['rows']; row++) {
      for (int col = 0; col < grid['cols']; col++) {
        String obj = objects[row][col];
        if (obj == "SoftBlock") {
          _view.addSoftBlock(row, col, "s_block.png");
        } else if (obj == "HardBlock") {
          _view.addHardBlock(row, col);
        } else if (obj == "Floor") {
          _view.addFloorBlock(row, col);
        } else if (obj == "PoweredFloor") {
          continue;
        }
      }
    }
    _syncPlayers(players);
    _syncBombs(bombs, gameTicks);
    _syncExplosions(explosions);
  }

  void _syncPlayers(List<dynamic> playersData) {
    final players = playersData.cast<Map<String, dynamic>>();

    for (int i = 0; i < players.length; i++) {
      final curr = players[i];
      final currPos = curr['position'];
      String cFacing = curr['facing'];
      Dir currFacing = Dir.values.firstWhere(
        (d) => d.name == cFacing.toLowerCase(),
      );

      final prev = _lastPlayers[i];
      String pFacing = prev['facing'];
      Dir prevFacing = Dir.values.firstWhere(
        (d) => d.name == pFacing.toLowerCase(),
      );

      _view.updatePlayerAtIndex(
        curr['id'],
        currPos['x'],
        currPos['y'],
        getPlayerSpriteOrientation(currFacing),
        prevFacing != currFacing,
        curr['state'] == "Moving",
        !curr['isDefeated'],
      );
    }

    _lastPlayers = players;
  }

  void _syncBombs(List<dynamic> bombs, int gameTicks) {
    final next = bombs.cast<Map<String, dynamic>>();

    for (final old in _lastBombs) {
      if (!next.any(
        (b) => b['cell'][0] == old['cell'][0] && b['cell'][1] == old['cell'][1],
      )) {
        _view.removeObject(old['cell'][0], old['cell'][1]);
      }
    }

    for (final curr in next) {
      final exists = _lastBombs.any(
        (b) =>
            b['cell'][0] == curr['cell'][0] && b['cell'][1] == curr['cell'][1],
      );

      exists
          ? _view.updateObject(
              curr['cell'][0],
              curr['cell'][1],
              'bomb',
              gameTicks % 10 == 0,
            )
          : _view.addBomb(curr['cell'][0], curr['cell'][1], "bomb1.png");
    }

    _lastBombs = next;
  }

  void _syncExplosions(List<dynamic> explosions) {
    final next = explosions.cast<Map<String, dynamic>>();

    if (_lastExplosions.isEmpty) {
      _view.removeAllExplosions();
    }

    for (final old in _lastExplosions) {
      if (!next.any(
        (e) => e['cell'][0] == old['cell'][0] && e['cell'][1] == old['cell'][1],
      )) {
        _view.removeObject(old['cell'][0], old['cell'][1]);
      }
    }

    for (final curr in next) {
      final exists = _lastExplosions.any(
        (e) =>
            e['cell'][0] == curr['cell'][0] && e['cell'][1] == curr['cell'][1],
      );

      exists
          ? _view.updateObject(
              curr['cell'][0],
              curr['cell'][1],
              "explosion",
              false,
            )
          : _view.addExplosion(
              curr['cell'][0],
              curr['cell'][1],
              "explosion.png",
            );
    }
    _lastExplosions = next;
  }

  // void _syncSoftBlocks(List<dynamic> softBlock) {
  //   final next = softBlock.cast<Map<String, dynamic>>();

  //   for (final old in _lastSoftBlocks) {
  //     if (!next.any(
  //       (b) => b['cell'][0] == old['cell'][0] && b['cell'][1] == old['cell'][1],
  //     )) {
  //       _view.removeObject(old['cell'][0], old['cell'][1]);
  //     }
  //   }

  //   for (final curr in next) {
  //     final img = getSoftBlockImage(0);
  //     final exists = _lastSoftBlocks.any(
  //       (b) =>
  //           b['cell'][0] == curr['cell'][0] && b['cell'][1] == curr['cell'][1],
  //     );

  //     exists
  //         ? _view.updateObject(
  //             curr['cell'][0],
  //             curr['cell'][1],
  //             "softblock",
  //             false,
  //           )
  //         : _view.addSoftBlock(curr['cell'][0], curr['cell'][1], img);
  //   }

  //   _lastSoftBlocks = next;
  // }

  @override
  void onMove(String inp) {
    _socket.sink.add(jsonEncode({inp}));
  }

  @override
  void onPlace() {
    _socket.sink.add(jsonEncode({"BOMB"}));
  }
}
