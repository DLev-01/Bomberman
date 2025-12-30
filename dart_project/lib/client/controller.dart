import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:js_interop';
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
  return animationFrames['explosion']![frame];
}

String getSoftBlockImage(int frame) {
  return animationFrames['soft_block']![frame];
}

class BomberController implements ViewObserver {
  final BombermanView _view;
  final WebSocketChannel _socket;

  // prev snapshot
  List<Map<String, dynamic>> _lastBombs = [];
  List<Map<String, dynamic>> _lastExplosions = [];
  List<Map<String, dynamic>> _lastPowerups = [];
  List<Map<String, dynamic>> _lastSoftBlocks = [];

  BomberController(this._view, this._socket);

  @override
  void start() async {
    _view.addObserver(this);
    await _view.start();
    _socket.stream.listen(_onServerMessage);
  }

  @override
  void initGrid() {
    for (int i = 0; i < gridRows; i++) {
      for (int j = 0; j < gridCols; j++) {
        _view.addFloorBlock(i, j);
      }
    }
  }

  void _onServerMessage(dynamic message) {
    final data = jsonDecode(message);
    if (data['type'] == 'init') {
      _initBlocks(data['hardblocks'], data['softblocks']);
    } else if (data['type'] == 'state') {
      _syncPlayers(data['players']);
      _syncBombs(data['bombs']);
      _syncExplosions(data['explosions']);
      _syncSoftBlocks(data['softblocks']);
      // _syncPowerups(data['powerups']);
    }
  }

  void _initBlocks(List<dynamic> hard, List<dynamic> soft) {
    final hardBlocks = hard.cast<Map<String, dynamic>>();
    final softBlocks = soft.cast<Map<String, dynamic>>();

    for (final hblock in hardBlocks) {
      _view.addHardBlock(hblock['r'], hblock['c']);
    }

    for (final sblock in softBlocks) {
      _view.addSoftBlock(
        sblock['r'],
        sblock['c'],
        getSoftBlockImage(sblock['frame']),
      );
    }

    _lastSoftBlocks = softBlocks;
  }

  void _syncSoftBlocks(List<dynamic> softblock) {
    final next = softblock.cast<Map<String, dynamic>>();

    for (final old in _lastSoftBlocks) {
      int oldR = old['r'], oldC = old['c'];
      bool stillExists = next.any((b) => b['r'] == oldR && b['c'] == oldC);

      if (!stillExists) {
        _view.removeObject(oldR, oldC);
        print("REMOVING A BOMB...");
      }
    }

    for (final curr in next) {
      int r = curr['r'], c = curr['c'], cFrame = curr['frame'];
      String img = getSoftBlockImage(cFrame);

      bool wasExisting = _lastSoftBlocks.any((b) => b['r'] == r && b['c'] == c);

      if (wasExisting) {
        _view.updateObject(r, c, img);
      } else {
        _view.addSoftBlock(r, c, img);
      }
    }

    _lastSoftBlocks = next;
  }

  void _syncBombs(List<dynamic> bombs) {
    final next = bombs.cast<Map<String, dynamic>>();

    for (final old in _lastBombs) {
      int oldR = old['r'], oldC = old['c'];
      bool stillExists = next.any((b) => b['r'] == oldR && b['c'] == oldC);

      if (!stillExists) {
        _view.removeObject(oldR, oldC);
        print("REMOVING A BOMB...");
      }
    }

    for (final curr in next) {
      int r = curr['r'], c = curr['c'], cFrame = curr['frame'];
      String img = getBombImage(cFrame);

      bool wasExisting = _lastBombs.any((b) => b['r'] == r && b['c'] == c);

      if (wasExisting) {
        _view.updateObject(r, c, img);
      } else {
        _view.addBomb(r, c, img);
      }
    }

    _lastBombs = next;
  }

  void _syncExplosions(List<dynamic> explosions) {
    final next = explosions.cast<Map<String, dynamic>>();
    for (final old in _lastExplosions) {
      int oldR = old['r'], oldC = old['c'];
      bool stillExists = next.any((e) => e['r'] == oldR && e['c'] == oldC);

      if (!stillExists) {
        _view.removeObject(oldR, oldC);
        print("REMOVING AN EXPLOSION...");
      }
    }

    for (final curr in next) {
      int r = curr['r'], c = curr['c'], cFrame = curr['frame'];
      String img = getExplosionImage(cFrame);

      bool wasExisting = _lastExplosions.any((e) => e['r'] == r && e['c'] == c);

      if (wasExisting) {
        _view.updateObject(r, c, img);
      } else {
        _view.addExplosion(r, c, img);
      }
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
    _socket.sink.add(jsonEncode({'type': 'stop'}));
  }

  @override
  void onPlace() {
    _socket.sink.add(jsonEncode({'type': 'bomb'}));
  }
}
