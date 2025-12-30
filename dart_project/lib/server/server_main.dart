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
      }
    });
  });
}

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

  final explosions = <Map<String, int>>[];
  final powerups = <Map<String, String>>[];
  final hardblocks = <Map<String, int>>[];
  final softblocks = <Map<String, int>>[];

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
        powerups.add({
          'r': r.toString(),
          'c': c.toString(),
          'type': _powerupType(block),
        });
      } else if (block is HardBlock) {
        hardblocks.add({'r': r, 'c': c});
      } else if (block is SoftBlock) {
        softblocks.add({'r': r, 'c': c});
      }
    }
  }

  final state = {
    'type': 'state',
    'players': players,
    'bombs': bombs,
    'explosions': explosions,
    'powerups': powerups,
    'hardblocks': hardblocks,
    'softblocks': softblocks,
  };

  socket.add(jsonEncode(state));
}
