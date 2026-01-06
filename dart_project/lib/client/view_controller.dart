import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';
import 'package:dart_project/common_types.dart';
import 'package:dart_project/client/view.dart';
import 'package:dart_project/client/observer.dart';
import 'package:dart_project/client/audio_helper.dart';

String getPlayerSpriteOrientation(Dir dir) {
  switch (dir) {
    case Dir.north:
      return 'back';
    case Dir.south:
      return 'front';
    case Dir.west:
      return 'left';
    case Dir.east:
      return 'right';
  }
}

String getExplosionOrientation(int dRow, int dCol) {
  if (dRow == 0 && dCol == 0) {
    return "explosion_base";
  } else if (dRow == 0) {
    return "explosion_x";
  } else {
    return "explosion_y";
  }
}

String parsePowerUpType(String p) {
  if (p == "fireup") {
    return "powerFire";
  } else if (p == "speedup") {
    return "powerSpeed";
  } else if (p == "bombup") {
    return "powerBomb";
  } else {
    return "unknown";
  }
}

bool powerChanged(int a1, int a2, int b1, int b2, int c1, int c2) {
  return a1 != a2 || b1 != b2 || c1 != c2;
}

class BomberController implements ViewObserver {
  final BombermanView _view;
  final WebSocketChannel _socket;
  final AudioManager _audio;
  bool didPlayEndSound = false;

  BomberController(this._view, this._socket, this._audio);

  // last snapshots
  List<Map<String, dynamic>> _lastBombs = [];
  List<Map<String, dynamic>> _lastExplosions = [];
  List<Map<String, dynamic>> _lastPlayers = [];
  List<Map<String, dynamic>> _lastSoftBlocks = [];
  List<Map<String, dynamic>> _lastPowerUps = [];

  @override
  void start() async {
    _view.addObserver(this);
    await _view.start();
    _socket.stream.listen(_onServerMessage);
  }

  @override
  void initGrid() {
    // RENDER MENU SCREEN HERE (IF EVER)
  }

  void _onServerMessage(dynamic message) {
    final data = jsonDecode(message);

    final state = data['game'];
    final pid = data['pid'];

    final grid = state['grid'];
    final players = state['players'];
    final explosions = state['explosions'];
    final bombs = state['bombs'];
    final softBlocks = [];
    final powerups = [];
    final gameTicks = state['timer'];
    final isGameOver = state['isGameDone'];

    final objects = grid['objs'];
    for (int row = 0; row < grid['rows']; row++) {
      for (int col = 0; col < grid['cols']; col++) {
        String obj = objects[row][col]['tag'];
        if (obj == "SoftBlock") {
          softBlocks.add({
            'cell': [row, col],
          });
        } else if (obj == "HardBlock") {
          _view.addHardBlock(row, col);
        } else if (obj == "Floor") {
          _view.addFloorBlock(row, col);
        } else if (obj == "PoweredFloor") {
          powerups.add({
            'cell': [row, col],
            'type': objects[row][col]['contents'] as String,
          });
        }
      }
    }

    _syncTimer(gameTicks);
    _syncPlayers(players, isGameOver, pid);
    _syncBombs(bombs, gameTicks);
    _syncExplosions(explosions, gameTicks);
    _syncSoftBlocks(softBlocks);
    _syncPowerUps(powerups, gameTicks);
  }

  void _syncTimer(int gameTicks) {
    int secs = gameTicks % 40 == 0 ? gameTicks ~/ 40 : gameTicks ~/ 40 + 1;
    int mins = secs ~/ 60;
    _view.addTimer(mins, secs % 60);
  }

  void _syncPlayers(List<dynamic> playersData, bool isGameOver, int pid) {
    final players = playersData.cast<Map<String, dynamic>>();
    final isDraw = !players.any((p) => p['state'] == "Defeated");

    int winnerID = -1;

    for (int i = 0; i < players.length; i++) {
      final curr = players[i];
      final currPos = curr['position'];
      String cFacing = curr['facing'];
      int cBombRange = curr['bombRange'];
      int cMaxBombs = curr['maxBombs'];
      int cSpeed = curr['speed'];

      Dir currFacing = Dir.values.firstWhere(
        (d) => d.name == cFacing.toLowerCase(),
      );

      if (_lastPlayers.isEmpty) {
        _view.addPlayer(
          curr['id'],
          currPos['y'],
          currPos['x'],
          getPlayerSpriteOrientation(currFacing),
        );
      } else {
        final prev = _lastPlayers[i];
        String pFacing = prev['facing'];
        int pBombRange = prev['bombRange'];
        int pMaxBombs = prev['maxBombs'];
        int pSpeed = prev['speed'];

        Dir prevFacing = Dir.values.firstWhere(
          (d) => d.name == pFacing.toLowerCase(),
        );

        _view.updatePlayerAtIndex(
          curr['id'],
          currPos['y'],
          currPos['x'],
          getPlayerSpriteOrientation(currFacing),
          prevFacing != currFacing,
          curr['state'] == "Moving",
          curr['state'] != "Defeated",
        );
        if (isGameOver && curr['id'] == pid && !didPlayEndSound) {
          if (isDraw) {
            playDrawAudio();
          } else {
            curr['state'] == "Defeated" ? playLoseAudio() : playWinAudio();
          }
          didPlayEndSound = true;
        }

        if (isGameOver) {
          if (!isDraw && !(curr['state'] == "Defeated")) {
            winnerID = curr['id'];
          }
        }

        if (prev['state'] as String != curr['state'] as String &&
            curr['state'] == "Defeated") {
          playDeadPlayerAudio();
        }

        if (powerChanged(
          cBombRange,
          pBombRange,
          cMaxBombs,
          pMaxBombs,
          cSpeed,
          pSpeed,
        )) {
          playPowerUpAudio();
        }
      }
    }
    if (isGameOver) {
      if (winnerID == -1) {
        _view.renderDrawMsg();
      } else if (winnerID == pid) {
        _view.renderWinMsg();
      } else {
        _view.renderLoseMsg(winnerID);
      }
    }

    _lastPlayers = players;
  }

  void _syncBombs(List<dynamic> bombs, int gameTicks) {
    final next = bombs.cast<Map<String, dynamic>>();

    for (final old in _lastBombs) {
      if (!next.any(
        (b) => b['cell'][0] == old['cell'][0] && b['cell'][1] == old['cell'][1],
      )) {
        _view.removeObject(old['cell'][0], old['cell'][1]);
      }
    }

    for (final curr in next) {
      final exists = _lastBombs.any(
        (b) =>
            b['cell'][0] == curr['cell'][0] && b['cell'][1] == curr['cell'][1],
      );

      exists
          ? _view.updateObject(
              curr['cell'][0],
              curr['cell'][1],
              'bomb',
              gameTicks % 10 == 0,
            )
          : _view.addBomb(curr['cell'][0], curr['cell'][1], "bomb1.png");
    }

    _lastBombs = next;
  }

  void _syncExplosions(List<dynamic> explosions, int gameTicks) {
    final next = explosions.cast<Map<String, dynamic>>();

    for (final old in _lastExplosions) {
      if (!next.any(
        (e) =>
            e['cell'][0] == old['cell'][0] &&
            e['cell'][1] == old['cell'][1] &&
            e['ogBomb'][0] == old['ogBomb'][0] &&
            e['ogBomb'][1] == old['ogBomb'][1],
      )) {
        int cRow = old['cell'][0], cCol = old['cell'][1];
        int ogRow = old['ogBomb'][0], ogCol = old['ogBomb'][1];
        _view.removeObject(cRow, cCol, key: "$cRow,$cCol,$ogRow,$ogCol");
      }
    }

    for (final curr in next) {
      final exists = _lastExplosions.any(
        (e) =>
            e['cell'][0] == curr['cell'][0] &&
            e['cell'][1] == curr['cell'][1] &&
            e['ogBomb'][0] == curr['ogBomb'][0] &&
            e['ogBomb'][1] == curr['ogBomb'][1],
      );

      int cRow = curr['cell'][0], cCol = curr['cell'][1];
      int ogRow = curr['ogBomb'][0], ogCol = curr['ogBomb'][1];
      String orientation = getExplosionOrientation(ogRow - cRow, ogCol - cCol);

      if (exists) {
        _view.updateObject(
          curr['cell'][0],
          curr['cell'][1],
          orientation,
          gameTicks % 6 == 0,
          key: "$cRow,$cCol,$ogRow,$ogCol",
        );
      } else {
        _view.addExplosion(
          curr['cell'][0],
          curr['cell'][1],
          "${orientation}0.png",
          "$cRow,$cCol,$ogRow,$ogCol",
        );
        playExplosionAudio();
      }
    }
    _lastExplosions = next;
  }

  void _syncPowerUps(List<dynamic> powerups, int gameTicks) {
    final next = powerups.cast<Map<String, dynamic>>();

    for (final old in _lastPowerUps) {
      if (!next.any(
        (e) => e['cell'][0] == old['cell'][0] && e['cell'][1] == old['cell'][1],
      )) {
        _view.removeObject(old['cell'][0], old['cell'][1]);
      }
    }

    for (final curr in next) {
      final exists = _lastPowerUps.any(
        (e) =>
            e['cell'][0] == curr['cell'][0] && e['cell'][1] == curr['cell'][1],
      );

      String powerUp = (curr['type'] as String).toLowerCase();
      exists
          ? _view.updateObject(
              curr['cell'][0],
              curr['cell'][1],
              powerUp,
              gameTicks % 10 == 0,
            )
          : _view.addPowerUp(
              curr['cell'][0],
              curr['cell'][1],
              "${parsePowerUpType(powerUp)}0.png",
            );
    }
    _lastPowerUps = next;
  }

  void _syncSoftBlocks(List<dynamic> softBlock) {
    final next = softBlock.cast<Map<String, dynamic>>();

    for (final old in _lastSoftBlocks) {
      if (!next.any(
        (b) => b['cell'][0] == old['cell'][0] && b['cell'][1] == old['cell'][1],
      )) {
        _view.removeObject(old['cell'][0], old['cell'][1]);
      }
    }

    for (final curr in next) {
      final exists = _lastSoftBlocks.any(
        (b) =>
            b['cell'][0] == curr['cell'][0] && b['cell'][1] == curr['cell'][1],
      );

      exists
          ? _view.updateObject(
              curr['cell'][0],
              curr['cell'][1],
              "softblock",
              false,
            )
          : _view.addSoftBlock(curr['cell'][0], curr['cell'][1], "s_block.png");
    }

    _lastSoftBlocks = next;
  }

  @override
  void onMove(String inp) {
    _socket.sink.add(inp);
  }

  @override
  void onPlace() {
    _socket.sink.add("BOMB");
  }

  void playExplosionAudio() {
    _audio.playEffect('Explosion0.mp3');
  }

  void playPowerUpAudio() {
    _audio.playEffect('PowerUp2.mp3');
  }

  void playWinAudio() {
    _audio.playUI('Victory0.mp3');
  }

  void playLoseAudio() {
    _audio.playUI('Lose.mp3');
  }

  void playDrawAudio() {
    _audio.playUI('Draw0.mp3');
  }

  void playDeadPlayerAudio() {
    _audio.playEffect('Dead1.mp3');
  }
}
