import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';
import 'package:dart_project/constants.dart';
import 'package:dart_project/common_types.dart';
import 'package:dart_project/client/view.dart';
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
  return animationFrames['explosion']![frame];
}

String getSoftBlockImage(int frame) {
  return animationFrames['soft_block']![frame];
}

class BomberController implements ViewObserver {
  final BombermanView _view;
  final WebSocketChannel _socket;

  BomberController(this._view, this._socket);

  // last snapshots
  List<Map<String, dynamic>> _lastBombs = [];
  List<Map<String, dynamic>> _lastExplosions = [];
  List<Map<String, dynamic>> _lastSoftBlocks = [];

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
        _syncBombs(data['bombs']);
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
        i,
        curr['x'],
        curr['y'],
        getPlayerImage(
          Dir.values.firstWhere((d) => d.name == curr['dir']),
          curr['frame'],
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
  }

  void _syncPlayers(List<dynamic> playersData) {
    final players = playersData.cast<Map<String, dynamic>>();

    for (int i = 0; i < players.length; i++) {
      final curr = players[i];

      _view.updatePlayerAtIndex(
        i,
        curr['x'],
        curr['y'],
        getPlayerImage(
          Dir.values.firstWhere((d) => d.name == curr['dir']),
          curr['frame'],
        ),
        curr['alive'],
      );
    }
  }

  void _syncBombs(List<dynamic> bombs) {
    final next = bombs.cast<Map<String, dynamic>>();

    for (final old in _lastBombs) {
      if (!next.any((b) => b['r'] == old['r'] && b['c'] == old['c'])) {
        _view.removeObject(old['r'], old['c']);
      }
    }

    for (final curr in next) {
      final img = getBombImage(curr['frame']);
      final exists = _lastBombs.any(
        (b) => b['r'] == curr['r'] && b['c'] == curr['c'],
      );

      exists
          ? _view.updateObject(curr['r'], curr['c'], img)
          : _view.addBomb(curr['r'], curr['c'], img);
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

    for (final curr in next) {
      final img = getExplosionImage(curr['frame']);
      final exists = _lastExplosions.any(
        (e) => e['r'] == curr['r'] && e['c'] == curr['c'],
      );

      exists
          ? _view.updateObject(curr['r'], curr['c'], img)
          : _view.addExplosion(curr['r'], curr['c'], img);
    }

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
      final img = getSoftBlockImage(curr['frame']);
      final exists = _lastSoftBlocks.any(
        (b) => b['r'] == curr['r'] && b['c'] == curr['c'],
      );

      exists
          ? _view.updateObject(curr['r'], curr['c'], img)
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
