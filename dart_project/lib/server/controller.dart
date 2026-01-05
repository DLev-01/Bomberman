import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dart_project/server/model_common.dart';
import 'package:dart_project/server/model/model.dart';

class ServerController {
  final int numPlayers;
  final int timerSeconds;

  final List<WebSocket> _clients = [];
  final Map<WebSocket, int> _socketPlayer = {};

  late BomberModel _model;

  bool _gameStarted = false;
  int _gameOverDelay = 2400;
  late Timer? _gameLoop;

  ServerController({
    required this.numPlayers,
    required this.timerSeconds,
  }) {
    _model = _initializeGame(timerSeconds, numPlayers);
  }

  Future<void> handleRequest(HttpRequest req) async {
    if (_gameStarted || _clients.length >= numPlayers) {
      req.response.statusCode = HttpStatus.forbidden;
      await req.response.close();
      return;
    }

    late WebSocket socket;
    try {
      socket = await WebSocketTransformer.upgrade(req);
    } catch (_) {
      await req.response.close();
      return;
    }

    _clients.add(socket);
    _socketPlayer[socket] = _clients.length - 1;

    print("Player ${_clients.length} connected");

    socket.listen(
      (message) => _onClientMessage(socket, message),
      onDone: () => _onClientDisconnect(socket),
    );

    if (!_gameStarted && _clients.length == numPlayers) {
      _startGameLoop();
    }
  }

  void _onClientMessage(WebSocket socket, dynamic message) {
    if (_model.isGameDone) return;
    final pid = _socketPlayer[socket]!;
    _handleClientMessage(_model, message, pid);
  }

  void _onClientDisconnect(WebSocket socket) {
    print("Player ${_socketPlayer[socket]! + 1} disconnected");
    _socketPlayer.remove(socket);
    _clients.remove(socket);
    socket.close();
  }

  void _startGameLoop() {
    _gameStarted = true;

    _gameLoop = Timer.periodic(
      const Duration(milliseconds: 25),
      (t) {
        _model.updateObjects();

        for (final s in _clients) {
          _sendState(_model, s);
        }

        if (_model.isGameDone) {
          _gameOverDelay -= 25;
          _model.updateAfterGameOver();
          if (_gameOverDelay <= 0) {
            t.cancel();
          }
        }
      },
    );
  }

  BomberModel _initializeGame(int timer, int numPlayers) {
    final wallGrid = BaseGrid(gridRows, gridCols)..generate();
    final bombGrid = BaseGrid(gridRows, gridCols);

    final players = [
      Player(1 * tileSize, 1 * tileSize, 1, 0),
      Player((gridRows - 2) * tileSize, (gridCols - 2) * tileSize, 1, 1),
      Player((gridRows - 2) * tileSize, 1 * tileSize, 1, 2),
      Player(1 * tileSize, (gridCols - 2) * tileSize, 1, 3),
    ];

    for (final p in players) {
      _fixSpawnPoint(wallGrid, p);
    }

    final activePlayers = players.take(numPlayers).toList();

    final powerups = <PowerupCreator>[
      () => FireUp(),
      () => BombUp(),
      () => SpeedUp(),
    ];

    return BomberModel(
      wallGrid,
      bombGrid,
      activePlayers,
      powerups,
      timer * fps,
    );
  }

  void _fixSpawnPoint(Grid wallGrid, Player p) {
    for (final cell in p.playerInitArea) {
      if (wallGrid.getBlockAt(cell.first, cell.second) is SoftBlock) {
        wallGrid.setBlockAt(cell.first, cell.second, FloorBlock());
      }
    }
  }

  void _handleClientMessage(BomberModel model, String message, int pid) {
    final player = model.players[pid];

    switch (message) {
      case "W":
        player.move(model.wallGrid, model.bombGrid, Dir.north);
        break;
      case "S":
        player.move(model.wallGrid, model.bombGrid, Dir.south);
        break;
      case "A":
        player.move(model.wallGrid, model.bombGrid, Dir.west);
        break;
      case "D":
        player.move(model.wallGrid, model.bombGrid, Dir.east);
        break;
      case "BOMB":
        final r = (player.posX + tileSize ~/ 2) ~/ tileSize;
        final c = (player.posY + tileSize ~/ 2) ~/ tileSize;
        player.placeBomb(
          model.bombGrid,
          NormalBomb(r, c, player.bombRadius),
        );
        break;
    }
  }

  void _sendState(BomberModel model, WebSocket socket) {
    final players = model.players.map((player) {
      return {
        'bombRange': player.bombRadius,
        'id': player.playerID,
        'isDefeated': !player.alive,
        'facing': player.facing.name,
        'maxBombs': player.bombLimit,
        'position': {'x': player.posY, 'y': player.posX},
        'targetPos': {'x': player.targetY, 'y': player.targetX},
        'speed': player.v,
        'state': player.isMoving ? "Moving" : "Idle",
      };
    }).toList();

    final bombs = <Map<String, dynamic>>[];
    for (final player in model.players) {
      for (final bomb in player.getBombs) {
        bombs.add({
          'cell': [bomb.row, bomb.col],
          'fuse': bomb.timeDetonation,
          'owner': player.playerID,
          'range': player.bombRadius,
        });
      }
    }

    final explosions = <Map<String, dynamic>>[];
    for (int r = 0; r < model.gridRows; r++) {
      for (int c = 0; c < model.gridCols; c++) {
        final block = model.bombGrid.getBlockAt(r, c);
        if (block is Explosion) {
          explosions.add({
            'cell': [r, c],
            'duration': block.timeLeft,
            'ogBomb': [block.bomb.row, block.bomb.col],
          });
        }
      }
    }

    final objs = <List<Map<String, dynamic>>>[];
    for (int r = 0; r < model.gridRows; r++) {
      final row = <Map<String, dynamic>>[];
      for (int c = 0; c < model.gridCols; c++) {
        final block = model.wallGrid.getBlockAt(r, c);
        if (block is SoftBlock) {
          row.add({'tag': 'SoftBlock'});
        } else if (block is HardBlock) {
          row.add({'tag': 'HardBlock'});
        } else if (block is Powerup) {
          row.add({'tag': 'PoweredFloor', 'contents': _powerupType(block)});
        } else {
          row.add({'tag': 'Floor'});
        }
      }
      objs.add(row);
    }

    socket.add(jsonEncode({
      'bombs': bombs,
      'cellSize': tileSize,
      'explosions': explosions,
      'grid': {
        'cols': gridCols,
        'rows': gridRows,
        'objs': objs,
      },
      'isGameDone': model.isGameDone,
      'players': players,
      'ticksPerSec': 1,
      'timer': model.ticks,
    }));
  }

  String _powerupType(Powerup p) {
    if (p is FireUp) return 'FireUp';
    if (p is BombUp) return 'BombUp';
    if (p is SpeedUp) return 'SpeedUp';
    return 'Unknown';
  }
}
