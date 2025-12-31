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

  final port = int.parse(args[1]);
  final clients = <WebSocket>[];
  final socketToPlayer = <WebSocket, int>{};

  BomberModel? model;

  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  print('Server running on port $port');

  server.listen((req) async {
    if (clients.length >= 2) {
      await req.response.close();
      return;
    }

    final socket = await WebSocketTransformer.upgrade(req);
    clients.add(socket);
    socketToPlayer[socket] = clients.length - 1;

    print('Player ${clients.length} connected');

    if (clients.length < 2) {
      socket.add(jsonEncode({'type': 'wait'}));
      return;
    }

    model ??= _initializeGame();

    for (final s in clients) {
      _sendInit(s, model!.wallGrid);
    }

    socket.listen((msg) {
      final pid = socketToPlayer[socket]!;
      _handleClientMessage(model!, msg, pid);
    });

    if (clients.length == 2) {
      Timer.periodic(const Duration(milliseconds: 100), (_) {
        model!.updateObjects();

        final state = _buildState(model!);
        final encoded = jsonEncode(state);

        for (final s in clients) {
          s.add(encoded);
        }
      });
    }
  });
}

BomberModel _initializeGame() {
  final wallGrid = BaseGrid(gridRows, gridCols, tileSize);
  wallGrid.generate();

  final bombGrid = BaseGrid(gridRows, gridCols, tileSize);

  final p1 = Player(
    1 * tileSize.toDouble(),
    1 * tileSize.toDouble(),
    0.618,
  );

  final p2 = Player(
    (gridCols - 2) * tileSize.toDouble(),
    (gridRows - 2) * tileSize.toDouble(),
    0.618,
  );

  _fixSpawnPoint(wallGrid, p1);
  _fixSpawnPoint(wallGrid, p2);

  return BomberModel(
    wallGrid,
    bombGrid,
    [p1, p2],
    [
      () => FireUp(),
      () => BombUp(),
      () => SpeedUp(),
    ],
  );
}

void _fixSpawnPoint(Grid grid, Player p) {
  final gx = (p.posX / tileSize).floor();
  final gy = (p.posY / tileSize).floor();

  const dirs = [
    [0, 0],
    [1, 0],
    [-1, 0],
    [0, 1],
    [0, -1],
  ];

  for (final d in dirs) {
    final r = gx + d[0];
    final c = gy + d[1];

    if (r < 0 || c < 0 ||
        r >= grid.gridRows ||
        c >= grid.gridCols) {
      continue;
    }

    if (grid.blocks[r][c] is SoftBlock) {
      grid.blocks[r][c] = FloorBlock();
    }
  }
}

void _handleClientMessage(
    BomberModel model, dynamic msg, int pid) {
  final data = jsonDecode(msg);
  final player = model.players[pid];

  switch (data['type']) {
    case 'move':
      player.move(
        model.wallGrid,
        model.bombGrid,
        Dir.values.firstWhere((d) => d.name == data['dir']),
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

void _sendInit(WebSocket socket, Grid wallGrid) {
  final hardblocks = [];
  final softblocks = [];

  for (int r = 0; r < wallGrid.gridRows; r++) {
    for (int c = 0; c < wallGrid.gridCols; c++) {
      final block = wallGrid.blocks[r][c];

      if (block is HardBlock) {
        hardblocks.add({'r': r, 'c': c});
      } else if (block is SoftBlock) {
        softblocks.add({
          'r': r,
          'c': c,
          'frame': block.frame,
        });
      }
    }
  }

  socket.add(jsonEncode({
    'type': 'init',
    'hardblocks': hardblocks,
    'softblocks': softblocks,
  }));
}

Map<String, dynamic> _buildState(BomberModel model) {
  final players = [];
  final bombs = [];
  final explosions = [];
  final softblocks = [];

  for (final p in model.players) {
    players.add({
      'x': p.posX,
      'y': p.posY,
      'alive': p.alive,
      'frame': p.frame,
    });

    for (final b in p.getBombs) {
      bombs.add({
        'r': b.row,
        'c': b.col,
        'frame': b.frame,
      });
    }
  }

  for (int r = 0; r < model.bombGrid.gridRows; r++) {
    for (int c = 0; c < model.bombGrid.gridCols; c++) {
      final block = model.bombGrid.blocks[r][c];
      if (block is Explosion) {
        explosions.add({'r': r, 'c': c});
      }
    }
  }

  for (int r = 0; r < model.wallGrid.gridRows; r++) {
    for (int c = 0; c < model.wallGrid.gridCols; c++) {
      final block = model.wallGrid.blocks[r][c];
      if (block is SoftBlock) {
        softblocks.add({
          'r': r,
          'c': c,
          'frame': block.frame,
        });
      }
    }
  }

  return {
    'type': 'state',
    'players': players,
    'bombs': bombs,
    'explosions': explosions,
    'softblocks': softblocks,
  };
}
