import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';
import 'package:dart_project/constants.dart';
import 'package:dart_project/client/view.dart';
import 'package:dart_project/common.dart';
import 'package:dart_project/client/observer.dart';

String getPlayerImage(Dir dir, int frame) {
  switch (dir) {
    case Dir.up:
      return playerAnimationFrames['p1']!['back']![frame];
    case Dir.down:
      return playerAnimationFrames['p1']!['front']![frame];
    case Dir.left:
      return playerAnimationFrames['p1']!['left']![frame];
    case Dir.right:
      return playerAnimationFrames['p1']!['right']![frame];
  }
}

String getBombImage(int frame) {
  return animationFrames['bomb']![frame];
}

String getExplosionImage(int frame) {
  return animationFrames['bomb']![frame];
}

class BomberController implements ViewObserver {
  final BombermanView _view;
  final WebSocketChannel _socket;

  // prev snapshot
  List<Map<String, dynamic>> _lastBombs = [];
  List<Map<String, dynamic>> _lastExplosions = [];
  List<Map<String, dynamic>> _lastPowerups = [];
  List<Map<String, dynamic>> _lastSoftBlocks = [];
  List<Map<String, dynamic>> _lastHardBlocks = [];

  BomberController(this._view, this._socket);

  @override
  void start() {
    _view.addObserver(this);
    _view.start();
    _socket.stream.listen(_onServerMessage);
  }

  @override
  void initGrid() {
    for (int i = 0; i < gridRows; i++) {
      for (int j = 0; j < gridCols; j++) {
        if (i == 0 || j == 0 || i == gridRows - 1 || j == gridCols - 1) {
          _view.addHardBlock(i, j);
        } else {
          _view.addFloorBlock(i, j);
        }
      }
    }
  }

  void _onServerMessage(dynamic message) {
    final data = jsonDecode(message);

    if (data['type'] != 'state') return;

    _syncBlocks(data['hardblocks'], data['softblocks']);
    _syncPlayers(data['players']);
    _syncBombs(data['bombs']);
    _syncExplosions(data['explosions']);
    // _syncPowerups(data['powerups']);
  }

  void _syncBlocks(List<dynamic> hard, List<dynamic> soft) {
    final hardBlocks = hard.cast<Map<String, dynamic>>();
    final softBlocks = soft.cast<Map<String, dynamic>>();

    if (_lastHardBlocks.isNotEmpty) {
      for (final hblock in hardBlocks) {
        _view.addHardBlock(hblock['r'], hblock['c']);
        _lastHardBlocks.add(hblock);
      }
    }

    for (final sblock in _lastSoftBlocks) {
      if (!softBlocks.any(
        (s) => s['r'] == sblock['r'] && s['c'] == sblock['c'],
      )) {
        _view.removeObject(sblock['r'], sblock['c']);
      }
    }

    for (final sblock in softBlocks) {
      if (!_lastSoftBlocks.any(
        (s) => s['r'] == sblock['r'] && s['c'] == sblock['c'],
      )) {
        _view.addSoftBlock(sblock['r'], sblock['c']);
      }
    }
  }

  void _syncBombs(List<dynamic> bombs) {
    final next = bombs.cast<Map<String, dynamic>>();

    for (final old in _lastBombs) {
      if (!next.any((b) => b['r'] == old['r'] && b['c'] == old['c'])) {
        _view.removeObject(old['r'], old['c']);
      }
    }

    for (final b in next) {
      _view.addFloorBlock(b['r'], b['c']);
      _view.addBomb(b['r'], b['c'], getBombImage(b['frame']));
    }

    _lastBombs = next;
  }

  void _syncExplosions(List<dynamic> explosions) {
    final next = explosions.cast<Map<String, dynamic>>();

    for (final old in _lastExplosions) {
      if (!next.any((e) => e['r'] == old['r'] && e['c'] == old['c'])) {
        _view.removeObject(old['r'], old['c']);
      }
    }

    for (final e in next) {
      _view.addExplosion(e['r'], e['c'], getExplosionImage(e['frame']));
    }

    _lastExplosions = next;
  }

  void _syncPlayers(List<dynamic> players) {
    final p = players.first;

    _view.updatePlayer(
      p['x'],
      p['y'],
      getPlayerImage(
        Dir.values.firstWhere((d) => d.name == p['dir']),
        p['frame'],
      ),
    );
  }

  @override
  void onMove(Dir direction) {
    _socket.sink.add(jsonEncode({'type': 'move', 'dir': direction.name}));
  }

  @override
  void onStop() {
    // _socket.sink.add(jsonEncode({'type': 'stop'}));
  }

  @override
  void onPlace() {
    _socket.sink.add(jsonEncode({'type': 'bomb'}));
  }
}
