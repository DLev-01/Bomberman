import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:dart_project/common.dart';
import 'package:dart_project/constants.dart';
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
  BomberModel? model;
  bool gameOver = false;
  String? gameResult;
  Timer? endTimer;

  server.listen((HttpRequest req) async {
    if (clients.length >= 2) {
      await req.response.close();
      return;
    }

    final socket = await WebSocketTransformer.upgrade(req);
    clients.add(socket);
    socketPlayer[socket] = clients.length - 1;
    print("Player ${clients.length} connected");

    if (clients.length < 2) {
      socket.add(jsonEncode({'type': 'wait'}));
      return;
    }

    model = _initializeGame();

<<<<<<< HEAD
    final wallGrid = BaseGrid(gridRows, gridCols, tileSize);
    wallGrid.generate();
    final bombGrid = BaseGrid(gridRows, gridCols, tileSize);

    final player = Player(
      1.5 * tileSize.toDouble(),
      1.5 * tileSize.toDouble(),
      0.618,
    );
    final powerups = <PowerupCreator>[
      () => FireUp(),
      () => BombUp(),
      () => SpeedUp(),
    ];
    final model = BomberModel(wallGrid, bombGrid, [player], powerups);

    clientSocket!.listen((message) {
      _handleClientMessage(model, message);
    });
    print(clientSocket == null ? "No socket" : "yes socket");
    _sendInitGrid(model.wallGrid, clientSocket!);
    Timer.periodic(Duration(milliseconds: 25), (_) {
      if (!model.isGameDone) {
        // temp
        model.updateObjects();
        _sendState(model, clientSocket!);
=======
    socket.listen((message) {
      final pid = socketPlayer[socket]!;
      if (!gameOver) {
        _handleClientMessage(model!, message, pid);
      }
    });

    Timer.periodic(Duration(milliseconds: 100), (_) {
      if (model == null) return;
      model!.updateObjects();
      for (var s in clients) {
        _sendState(model!, s);
>>>>>>> 61a3a9728399425bb6f5f441a749b03c047e76d4
      }
    });
  });
}

<<<<<<< HEAD
void _handleClientMessage(BomberModel model, dynamic message) {
  final data = jsonDecode(message);
=======
BomberModel _initializeGame() {
  final wallGrid = BaseGrid(gridRows, gridCols, tileSize);
  wallGrid.generate();
  final bombGrid = BaseGrid(gridRows, gridCols, tileSize);

  final p1 = Player(1 * tileSize.toDouble(), 1 * tileSize.toDouble(), 0.618);
  final p2 = Player((gridCols - 2) * tileSize.toDouble(),
      (gridRows - 2) * tileSize.toDouble(), 0.618);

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

void _fixSpawnPoint(Grid wallGrid, Player p){
  final dir = [[1,0],[-1,0],[0,1],[0,-1], [0,0]];
    for (final d in dir){
      int dx = d[0], dy = d[1];

      int px = (p.posX / tileSize).floor();
      int py = (p.posX / tileSize).floor();
      if (wallGrid.blocks[px+dx][py+dy] is SoftBlock) {
        wallGrid.blocks[px+dx][py+dy] = FloorBlock();
      }
    }
}

void _handleClientMessage(BomberModel model, dynamic message, int pid) {
  final data = jsonDecode(message);
  final player = model.players[pid];
  
>>>>>>> 61a3a9728399425bb6f5f441a749b03c047e76d4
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

void _sendInitGrid(Grid grid, WebSocket socket) {
  final hardblocks = [];
  final softblocks = [];

  for (int r = 0; r < grid.gridRows; r++) {
    for (int c = 0; c < grid.gridCols; c++) {
      final block = grid.getBlockAt(r, c);
      if (block is HardBlock) {
        hardblocks.add({'r': r, 'c': c});
      } else if (block is SoftBlock) {
        softblocks.add({'r': r, 'c': c, 'frame': 0});
      }
    }
  }

  final initState = {
    'type': 'init',
    'hardblocks': hardblocks,
    'softblocks': softblocks,
  };
  print("SENDING INIT MESSAGE...");
  socket.add(jsonEncode(initState));
}

void _sendState(BomberModel model, WebSocket socket) {
  final players = model.players
      .map((p) => {
            'x': p.posX,
            'y': p.posY,
            'alive': p.alive,
            'frame': p.frame,
          })
      .toList();

  final bombs = model.players
      .expand((p) => p.getBombs)
      .map((b) => {'r': b.row, 'c': b.col, 'frame': b.frame})
      .toList();

  final explosions = [];
  final powerups = [];
  final softblocks = [];

  for (int r = 0; r < model.gridRows; r++) {
    for (int c = 0; c < model.gridCols; c++) {
      final block = model.bombGrid.blocks[r][c];
      if (block is Explosion) {
        explosions.add({'r': r, 'c': c, 'frame': block.frame});
      }
    }
  }

  for (int r = 0; r < model.gridRows; r++) {
    for (int c = 0; c < model.gridCols; c++) {
      final block = model.wallGrid.blocks[r][c];
      if (block is Powerup) {
        powerups.add({'r': r, 'c': c, 'ptype': _powerupType(block)});
      } else if (block is SoftBlock) {
        softblocks.add({'r': r, 'c': c, 'frame': 0});
      }
    }
  }

  final state = {
    'type': 'state',
<<<<<<< HEAD
    'players': [
      {
        'x': p.posX,
        'y': p.posY,
        'alive': p.alive,
        'dir': p.facing.name,
        'frame': p.frame,
      },
    ],
=======
    'players': players,
>>>>>>> 61a3a9728399425bb6f5f441a749b03c047e76d4
    'bombs': bombs,
    'explosions': explosions,
    'powerups': powerups,
    'softblocks': softblocks,
  };

<<<<<<< HEAD
  print(state['players']);

=======
>>>>>>> 61a3a9728399425bb6f5f441a749b03c047e76d4
  socket.add(jsonEncode(state));
}
