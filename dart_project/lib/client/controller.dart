import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';
import 'package:dart_project/constants.dart';
import 'package:dart_project/common_types.dart';
import 'package:dart_project/client/view.dart';
import 'package:dart_project/client/observer.dart';

String getPlayerSpriteOrientation(Dir dir) {
  switch (dir) {
    case Dir.up:
      return 'back';
    case Dir.down:
      return 'front';
    case Dir.left:
      return 'left';
    case Dir.right:
      return 'right';
  }
}

String getBombImage(int frame) {
  return animationFrames['bomb']![frame];
}

String getExplosionImage(int frame) {
  return animationFrames['explosion']![frame];
}

String getSoftBlockImage(int frame) {
  return animationFrames['softblock']![frame];
}

class BomberController implements ViewObserver {
  final BombermanView _view;
  final WebSocketChannel _socket;

  BomberController(this._view, this._socket);

  // last snapshots
  List<Map<String, dynamic>> _lastBombs = [];
  List<Map<String, dynamic>> _lastExplosions = [];
  List<Map<String, dynamic>> _lastSoftBlocks = [];
  List<Map<String, dynamic>> _lastPlayers = [];

  @override
  void start() async {
    _view.addObserver(this);
    await _view.start();
    _socket.stream.listen(_onServerMessage);
  }

  @override
  void initGrid() {
    for (int r = 0; r < gridRows; r++) {
      for (int c = 0; c < gridCols; c++) {
        _view.addFloorBlock(r, c);
      }
    }
  }

  void _onServerMessage(dynamic message) {
    final data = jsonDecode(message);

    switch (data['type']) {
      case 'init':
        _initGame(data['hardblocks'], data['softblocks'], data['players']);
        break;

      case 'state':
        _syncPlayers(data['players']);
        _syncBombs(data['bombs'], data['tick']);
        _syncExplosions(data['explosions']);
        _syncSoftBlocks(data['softblocks']);
        break;
    }
  }

  void _initGame(
    List<dynamic> hard,
    List<dynamic> soft,
    List<dynamic> playersData,
  ) {
    final players = playersData.cast<Map<String, dynamic>>();
    for (int i = 0; i < players.length; i++) {
      final curr = players[i];

      _view.addPlayer(
        curr['id'],
        curr['x'],
        curr['y'],
        getPlayerSpriteOrientation(
          Dir.values.firstWhere((d) => d.name == curr['dir']),
        ),
      );
    }

    for (final h in hard) {
      _view.addHardBlock(h['r'], h['c']);
    }

    for (final s in soft) {
      _view.addSoftBlock(s['r'], s['c'], getSoftBlockImage(s['frame']));
    }

    _lastSoftBlocks = soft.cast<Map<String, dynamic>>();
    _lastPlayers = players;
  }

  void _syncPlayers(List<dynamic> playersData) {
    final players = playersData.cast<Map<String, dynamic>>();

    for (int i = 0; i < players.length; i++) {
      final curr = players[i];
      final prev = _lastPlayers[i];

      _view.updatePlayerAtIndex(
        curr['id'],
        curr['x'],
        curr['y'],
        getPlayerSpriteOrientation(
          Dir.values.firstWhere((d) => d.name == curr['dir']),
        ),
        prev['dir'] != curr['dir'],
        curr['moving'],
        curr['alive'],
      );
    }

    _lastPlayers = players;
  }

  void _syncBombs(List<dynamic> bombs, int gameTicks) {
    final next = bombs.cast<Map<String, dynamic>>();

    for (final old in _lastBombs) {
      if (!next.any((b) => b['r'] == old['r'] && b['c'] == old['c'])) {
        _view.removeObject(old['r'], old['c']);
      }
    }

    for (final curr in next) {
      final img = getBombImage(0);
      final exists = _lastBombs.any(
        (b) => b['r'] == curr['r'] && b['c'] == curr['c'],
      );

      exists
          ? _view.updateObject(
              curr['r'],
              curr['c'],
              'bomb',
              gameTicks % 10 == 0,
            )
          : _view.addBomb(curr['r'], curr['c'], img);
    }

    _lastBombs = next;
  }

  void _syncExplosions(List<dynamic> explosions) {
    final next = explosions.cast<Map<String, dynamic>>();

    if (_lastExplosions.isEmpty) {
      _view.removeAllExplosions();
    }

    for (final old in _lastExplosions) {
      if (!next.any((e) => e['r'] == old['r'] && e['c'] == old['c'])) {
        _view.removeObject(old['r'], old['c']);
      }
    }

    for (final curr in next) {
      final img = getExplosionImage(0);
      final exists = _lastExplosions.any(
        (e) => e['r'] == curr['r'] && e['c'] == curr['c'],
      );

      exists
          ? _view.updateObject(curr['r'], curr['c'], "explosion", false)
          : _view.addExplosion(curr['r'], curr['c'], img);
    }
    print(_lastExplosions);
    print(next);
    _lastExplosions = next;
  }

  void _syncSoftBlocks(List<dynamic> softBlock) {
    final next = softBlock.cast<Map<String, dynamic>>();

    for (final old in _lastSoftBlocks) {
      if (!next.any((b) => b['r'] == old['r'] && b['c'] == old['c'])) {
        _view.removeObject(old['r'], old['c']);
      }
    }

    for (final curr in next) {
      final img = getSoftBlockImage(0);
      final exists = _lastSoftBlocks.any(
        (b) => b['r'] == curr['r'] && b['c'] == curr['c'],
      );

      exists
          ? _view.updateObject(curr['r'], curr['c'], "softblock", false)
          : _view.addSoftBlock(curr['r'], curr['c'], img);
    }

    _lastSoftBlocks = next;
  }

  @override
  void onMove(Dir direction) {
    _socket.sink.add(jsonEncode({'type': 'move', 'dir': direction.name}));
  }

  @override
  void onStop() {
    _socket.sink.add(jsonEncode({'type': 'stop'}));
  }

  @override
  void onPlace() {
    _socket.sink.add(jsonEncode({'type': 'bomb'}));
  }
}
