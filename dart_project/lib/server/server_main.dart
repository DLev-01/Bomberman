import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:dart_project/server/model_common.dart';
import 'package:dart_project/server/model/model.dart';

void main(List<String> args) async {
  if (args.length != 4 || args[2] != "--host") {
    print(
      'Usage: dart run server_main.dart <number of players> <timer> --host <port>',
    );
    return;
  }

  final int numPlayers = int.tryParse(args[0])!;
  if (numPlayers < 2 || numPlayers > 4) {
    print('The number of players must be between 2 to 4');
  }
  final int timer = int.tryParse(args[1])!;
  if (timer < 30 || timer > 600) {
    print('Timer must be between 30 and 600');
    return;
  }
  final int port = int.tryParse(args[3])!;
  final clients = <WebSocket>[];
  final socketPlayer = <WebSocket, int>{};

  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  print("SERVER LISTENING ON PORT $port");
  BomberModel model = _initializeGame(timer, numPlayers);
  bool gameStarted = false;
  int gameOverDelay = 1000;
  Timer? gameLoop;

  server.listen((HttpRequest req) async {
    if (gameStarted || clients.length >= numPlayers) {
      req.response.statusCode = HttpStatus.forbidden;
      await req.response.close();
      return;
    }

    WebSocket socket;
    try {
      socket = await WebSocketTransformer.upgrade(req);
    } catch (e) {
      print("Websocket upgrade failed!");
      await req.response.close();
      return;
    }

    clients.add(socket);
    socketPlayer[socket] = clients.length - 1;

    print("Player ${clients.length} connected");
    print("There are ${clients.length} players connected.");

    socket.listen(
      (message) {
        final pid = socketPlayer[socket]!;
        if (!model.isGameDone) {
          _handleClientMessage(model, message, pid);
        }
      },
      onDone: () {
        print("Player ${socketPlayer[socket]! + 1} disconnected");

        socketPlayer.remove(socket);
        clients.remove(socket);
        socket.close();
      },
    );

    if (!gameStarted && clients.length == numPlayers) {
      gameStarted = true;
    }

    if (gameStarted && clients.length == numPlayers) {
      gameLoop = Timer.periodic(Duration(milliseconds: 25), (t) {
        model.updateObjects();
        for (var s in clients) {
          _sendState(model, s);
        }

        if (model.isGameDone) {
          gameOverDelay -= 25;
          model.updateAfterGameOver();
          if (gameOverDelay <= 0) {
            t.cancel();
          }
        }
      });
    }
  });
}

BomberModel _initializeGame(int timer, int numPlayers) {
  final wallGrid = BaseGrid(gridRows, gridCols);
  wallGrid.generate();
  final bombGrid = BaseGrid(gridRows, gridCols);

  final p1 = Player(1 * tileSize, 1 * tileSize, 1, 0);
  final p2 = Player((gridRows - 2) * tileSize, (gridCols - 2) * tileSize, 1, 1);
  final p3 = Player((gridRows - 2) * tileSize, 1 * tileSize, 1, 2);
  final p4 = Player(1 * tileSize, (gridCols - 2) * tileSize, 1, 3);

  final players = [p1, p2, p3, p4];

  for (var p in players) {
    _fixSpawnPoint(wallGrid, p);
  }

  List<Player> activePlayers = [];

  for (int i = 0; i < numPlayers; i++) {
    activePlayers.add(players[i]);
  }

  final powerups = <PowerupCreator>[
    () => FireUp(),
    () => BombUp(),
    () => SpeedUp(),
  ];

  return BomberModel(wallGrid, bombGrid, activePlayers, powerups, timer * fps);
}

void _fixSpawnPoint(Grid wallGrid, Player p) {
  for (Cell cell in p.playerInitArea) {
    if (wallGrid.getBlockAt(cell.first, cell.second) is SoftBlock) {
      wallGrid.setBlockAt(cell.first, cell.second, FloorBlock());
    }
  }
}

void _handleClientMessage(BomberModel model, dynamic message, int pid) {
  final player = model.players[pid];
  switch (message as String) {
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
      int r = (player.posX + (tileSize ~/ 2)) ~/ tileSize,
          c = (player.posY + (tileSize ~/ 2)) ~/ tileSize;
      Bomb bomb = NormalBomb(r, c, player.bombRadius);
      player.placeBomb(model.bombGrid, bomb);
  }
}

String _powerupType(Powerup p) {
  if (p is FireUp) return 'FireUp';
  if (p is BombUp) return 'BombUp';
  if (p is SpeedUp) return 'SpeedUp';
  return 'Unknown';
}

void _sendState(BomberModel model, WebSocket socket) {
  final players = [];
  for (final player in model.players) {
    final Map<String, dynamic> p = {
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
    players.add(p);
  }

  final bombs = [];
  for (final player in model.players) {
    for (final bomb in player.getBombs) {
      final Map<String, dynamic> b = {
        "cell": [bomb.row, bomb.col],
        "fuse": bomb.timeDetonation,
        "owner": player.playerID,
        "range": player.bombRadius,
      };
      bombs.add(b);
    }
  }

  final explosions = [];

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

  final objs = [];
  for (int r = 0; r < model.gridRows; r++) {
    final row = [];
    for (int c = 0; c < model.gridCols; c++) {
      final block = model.wallGrid.getBlockAt(r, c);
      if (block is SoftBlock) {
        row.add({'tag': "SoftBlock"});
      } else if (block is HardBlock) {
        row.add({'tag': "HardBlock"});
      } else if (block is Powerup) {
        // should be checked first since Powerup <: floorblock
        row.add({'contents': _powerupType(block), 'tag': 'PoweredFloor'});
      } else if (block is FloorBlock) {
        row.add({'tag': 'Floor'});
      }
    }
    objs.add(row);
  }

  final state = {
    'bombs': bombs,
    'cellSize': tileSize,
    'explosions': explosions,
    'grid': {'cols': gridCols, 'rows': gridRows, 'objs': objs},
    'isGameDone': model.isGameDone,
    'players': players,
    'ticksPerSec': 1,
    'timer': model.ticks,
  };

  socket.add(jsonEncode(state));
}
