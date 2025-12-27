import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:dart_project/common.dart';
import 'package:dart_project/constants.dart';
import 'package:dart_project/server/model/model.dart';

int port = 15000;
void main(List<String> args) async {
  print("Server on port:$port ...");
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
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

    final wallGrid = BaseGrid(gridRows, gridCols);
    wallGrid.generate();
    final bombGrid = BaseGrid(gridRows, gridCols);

    final player = Player(1 * tileSize.toDouble(), 1 * tileSize.toDouble(), 1.0);
    final powerups = <PowerupCreator>[() => FireUp(), () => BombUp(), () => SpeedUp()];
    final model = BomberModel(wallGrid, bombGrid, [player], powerups);

    clientSocket!.listen((message) {
      _handleClientMessage(model, message);
    });

    Timer.periodic(Duration(milliseconds: 100), (_) {
      model.updateObjects();
      _sendState(model, clientSocket!);
    });
  });
}

void _handleClientMessage(BomberModel model, dynamic message) {
  final data = jsonDecode(message);

  switch (data['type']) {
    case 'move':
      final dir = data['dir'] as String;
      model.players[0].move(model.wallGrid, model.bombGrid, Dir.values.firstWhere((d) => d.name == dir));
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

void _sendState(BomberModel model, WebSocket socket) {
  final p = model.players[0];
  final bombs = model.players[0].getBombs.map((b) => {
        'r': b.row,
        'c': b.col,
        'frame': b.frame,
      }).toList();

  final explosions = <Map<String, int>>[];
  for (int r = 0; r < model.gridRows; r++) {
    for (int c = 0; c < model.gridCols; c++) {
      if (model.bombGrid.blocks[r][c] is Explosion) {
        explosions.add({
          'r': r,
          'c': c,
        });
      }
    }
  }

  final powerups = <Map<String, String>>[];
  for (int r = 0; r < model.gridRows; r++) {
    for (int c = 0; c < model.gridCols; c++) {
      final block = model.wallGrid.blocks[r][c];
      if (block is Powerup) {
        powerups.add({
          'r': r.toString(),
          'c': c.toString(),
          'type': _powerupType(block),
        });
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
        'sprite': p.img,
      },
    ],
    'bombs': bombs,
    'explosions': explosions,
    'powerups': powerups,
  };

  socket.add(jsonEncode(state));
}

