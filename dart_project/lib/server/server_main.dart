import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:dart_project/common.dart';
import 'package:dart_project/constants.dart';
import 'package:dart_project/server/model/model.dart';

int port = 15000;
void main(List<String> args) async {
  print("Server on port:$port ...");
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  WebSocket? clientSocket;

  server.listen((HttpRequest req) async {
    if (!WebSocketTransformer.isUpgradeRequest(req)) {
      req.response.statusCode = HttpStatus.forbidden;
      await req.response.close();
      return;
    }

    if (clientSocket != null) {
      req.response.statusCode = HttpStatus.forbidden;
      await req.response.close();
      return;
    }

    clientSocket = await WebSocketTransformer.upgrade(req);
    print("Client connected");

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
      }
    });
  });
}

void _handleClientMessage(BomberModel model, dynamic message) {
  final data = jsonDecode(message);
  switch (data['type']) {
    case 'move':
      final dir = data['dir'] as String;
      model.players[0].move(
        model.wallGrid,
        model.bombGrid,
        Dir.values.firstWhere((d) => d.name == dir),
      );
      break;

    case 'stop':
      model.players[0].stopPlayer();
      break;

    case 'bomb':
      model.players[0].placeBomb(model.bombGrid);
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
  final p = model.players[0];
  final bombs = model.players[0].getBombs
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
    'players': [
      {
        'x': p.posX,
        'y': p.posY,
        'alive': p.alive,
        'dir': p.facing.name,
        'frame': p.frame,
      },
    ],
    'bombs': bombs,
    'explosions': explosions,
    'powerups': powerups,
    'softblocks': softblocks,
  };

  print(state['players']);

  socket.add(jsonEncode(state));
}
