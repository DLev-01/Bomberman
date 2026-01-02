import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:dart_project/server/model_common.dart';
import 'package:dart_project/server/model/model.dart';

void main(List<String> args) async {
  if (args.length != 2 || args[0] != '--host') {
    print('Usage: dart run server_main.dart --host <port>');
    return;
  }

  final int port = int.tryParse(args[1])!;
  final clients = <WebSocket>[];
  final socketPlayer = <WebSocket, int>{};

  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  print("SERVER LISTENING ON PORT $port");
  BomberModel model = _initializeGame();
  Timer? gameLoop;

  server.listen((HttpRequest req) async {
    if (clients.length > 2) {
      await req.response.close();
      return;
    }

    final socket = await WebSocketTransformer.upgrade(req);
    clients.add(socket);
    socketPlayer[socket] = clients.length - 1;

    print("Player ${clients.length} connected");
    print("There are ${clients.length} players connected.");

    socket.listen((message) {
      final pid = socketPlayer[socket]!;
      if (!model.isGameDone) {
        _handleClientMessage(model, message, pid);
      }
    });

    if (clients.length == 2) {
      gameLoop = Timer.periodic(Duration(milliseconds: 25), (t) {
        model.updateObjects();
        for (var s in clients) {
          _sendState(model, s);
        }
        
        if (model.isGameDone){
          t.cancel();
        }
      });
    }
  });
}

BomberModel _initializeGame() {
  final wallGrid = BaseGrid(gridRows, gridCols);
  wallGrid.generate();
  final bombGrid = BaseGrid(gridRows, gridCols);

  final p1 = Player(1 * tileSize, 1 * tileSize, 1, 0);
  final p2 = Player(
    (gridRows - 1) * tileSize,
    (gridCols - 1) * tileSize,
    1,
    1,
  );

  final players = [p1, p2];

  for (var p in players) {
    _fixSpawnPoint(wallGrid, p);
  }

  final powerups = <PowerupCreator>[
    () => FireUp(),
    () => BombUp(),
    () => SpeedUp(),
  ];

  return BomberModel(wallGrid, bombGrid, players, powerups);
}

void _fixSpawnPoint(Grid wallGrid, Player p) {
  for (Pair cell in p.playerInitArea) {
    if (wallGrid.getBlockAt(cell.first, cell.second) is SoftBlock) {
      wallGrid.setBlockAt(cell.first, cell.second, FloorBlock());
    }
  }
}

void _handleClientMessage(BomberModel model, dynamic message, int pid) {
  final data = jsonDecode(message);
  final player = model.players[pid];

  switch (data['type']) {
    case 'move':
      final dir = data['dir'] as String;
      player.move(
        model.wallGrid,
        model.bombGrid,
        Dir.values.firstWhere((d) => d.name == dir),
      );
      break;

    case 'stop':
      player.stopPlayer();
      break;

    case 'bomb':
      player.placeBomb(model.bombGrid);
      break;
  }
}

String _powerupType(Powerup p) {
  if (p is FireUp) return 'FireUp';
  if (p is BombUp) return 'BombUp';
  if (p is SpeedUp) return 'SpeedUp';
  return 'Unknown';
}

// void _sendInitMessage(BomberModel model, WebSocket socket) {
//   final hardblocks = [];
//   final softblocks = [];

//   for (int r = 0; r < model.gridRows; r++) {
//     for (int c = 0; c < model.gridCols; c++) {
//       final block = model.wallGrid.getBlockAt(r, c);
//       if (block is HardBlock) {
//         hardblocks.add({'r': r, 'c': c});
//       } else if (block is SoftBlock) {
//         softblocks.add({'r': r, 'c': c, 'frame': 0});
//       }
//     }
//   }

//   final players = model.players
//       .map(
//         (p) => {
//           'x': p.posX,
//           'y': p.posY,
//           'alive': p.alive,
//           'dir': p.facing.name,
//           'id': p.playerID,
//           'moving': p.isMoving,
//         },
//       )
//       .toList();

//   final initState = {
//     'type': 'init',
//     'hardblocks': hardblocks,
//     'softblocks': softblocks,
//     'players': players,
//   };

//   print("SENDING INIT MESSAGE...");
//   print(initState['players']);

//   for (int i = 0; i < model.gridRows; i++) {
//     List<String> row = [];
//     for (int j = 0; j < model.gridCols; j++) {
//       row.add(model.wallGrid.getBlockAt(i, j).name);
//     }
//     print(row);
//   }
//   socket.add(jsonEncode(initState));
// }

void _sendState(BomberModel model, WebSocket socket) {
  final players = [];
  for (final player in model.players) {
    final Map<String,dynamic> p = {
      'bombRange' : player.bombRadius,
      'id' : player.playerID,
      'isDefeated' : !player.alive,
      'maxBombs' : player.bombLimit,
      'position': {
        'x' : player.posX,
        'y' : player.posY
      },
      'speed' : player.v,
    };
    players.add(p);
  }
 
  final bombs = [];
  for (final player in model.players) {
    for (final bomb in player.getBombs) {
      final Map<String,dynamic> b = {
        "cell" : [bomb.row, bomb.col],
        "fuse" : bomb.timeDetonation,
        "owner" : player.playerID,
        "range" : player.bombRadius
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
          'cell' : [r, c],
          'duration': block.timeLeft,
          'ogBomb' : [block.bomb.row, block.bomb.col]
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
        row.add({'tag' : "SoftBlock"});
      } 
      else if (block is HardBlock) {
        row.add({'tag' : "HardBlock"});
      }
      else if (block is FloorBlock) {
        row.add({'tag' : 'Floor'});
      } 
      else if (block is Powerup) {
        row.add({
          'contents' : _powerupType(block),
          'tag': 'PoweredFloor'
        });
      }
    }
    objs.add(row);
  }

  final state = {
    'bombs': bombs,
    'cellSize' : tileSize,
    'explosions': explosions,
    'grid' : {
      'cols' : gridCols,
      'rows' : gridRows,
      'objs' : objs
    },
    'isGameDone' : model.isGameDone,
    'players': players,
    'ticksPerSec' : 1,
    'timer': model.ticks,
  };

  socket.add(jsonEncode(state));
}
