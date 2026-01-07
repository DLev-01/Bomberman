import 'dart:async';
import 'package:dart_project/client/observer.dart';
import 'package:flame/camera.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/experimental.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:dart_project/constants.dart';

class BombermanView {
  BomberGame? _game;
  late final List<ViewObserver> _observers = [];
  final Map<String, Sprite> _sprites = {};

  void addObserver(ViewObserver observer) {
    _observers.add(observer);
  }

  Future<void> start() async {
    assert(_observers.isNotEmpty);
    _game = BomberGame(observer: _observers.first, sprites: _sprites);
    runApp(GameWidget(game: _game!, autofocus: true));
    await _game!.done;
  }

  void addPlayer(int id, int initRow, int initCol, String dir) {
    String spriteImg = playerAnimationFrames[id]![dir]![0];
    _game?.addPlayer(id, initRow, initCol, _sprites[spriteImg]!);
  }

  void updatePlayerAtIndex(
    int id,
    int row,
    int col,
    String dir,
    bool changedDir,
    bool isMoving,
    bool isAlive,
  ) {
    if (!isAlive) {
      _game?.removePlayer(id);
    } else {
      _game?.updatePlayer(id, row, col, dir, isMoving, changedDir);
    }
  }

  void updateObject(
    int row,
    int col,
    String obj,
    bool turnNextFrame, {
    String key = "",
  }) {
    _game?.updateObject(row, col, obj, turnNextFrame, key);
  }

  void removeObject(int row, int col, {String key = ""}) {
    _game?.removeObject(row, col, key);
  }

  void addTimer(int mins, int secs) {
    final text = secs >= 10
        ? mins >= 10
              ? "$mins:$secs"
              : "0$mins:$secs"
        : mins >= 10
        ? "$mins:0$secs"
        : "0$mins:0$secs";

    final textPaint = TextPaint(
      style: TextStyle(
        color: const Color.fromARGB(255, 255, 255, 255),
        fontSize: (tileSize - 3).toDouble(),
      ),
    );
    TextComponent timer = TextComponent(
      text: text,
      position: Vector2(
        (0 * tileSize).toDouble(),
        ((gridRows - 0.2) * tileSize).toDouble(),
      ),
      anchor: Anchor.topLeft,
      textRenderer: textPaint,
    );
    _game?.addText(timer, gridRows, 0);
  }

  void addSoftBlock(int row, int col, String img) {
    Sprite softBlock = _sprites[img]!;
    _game?.addObject(row, col, softBlock, 1);
  }

  void addHardBlock(int row, int col) {
    Sprite hardBlock = _sprites['hard_block.png']!;
    _game?.addStaticObject(row, col, hardBlock, 1);
  }

  void addFloorBlock(int row, int col) {
    Sprite floorBlock = _sprites['floor_block.png']!;
    _game?.addStaticObject(row, col, floorBlock, 0);
  }

  void addBomb(int row, int col, String img) {
    // print("Adding Bomb...");
    Sprite bomb = _sprites[img]!;
    _game?.addObject(row, col, bomb, 1);
  }

  void addPowerUp(int row, int col, String img) {
    _game?.addObject(row, col, _sprites[img]!, 1);
  }

  void addExplosion(int row, int col, String img, String key) {
    // print("Adding Explosion...");
    _game?.addObject(row, col, _sprites[img]!, 1, key: key);
  }

  void renderDrawMsg() {
    final textPaint = TextPaint(
      style: TextStyle(
        color: const Color.fromARGB(255, 255, 255, 255),
        fontSize: (tileSize - 3).toDouble(),
      ),
    );
    TextComponent msg = TextComponent(
      text: "Game ends in Draw!",
      position: Vector2(
        ((gridCols ~/ 2) * tileSize).toDouble(),
        ((gridRows - 0.2) * tileSize).toDouble(),
      ),
      anchor: Anchor.topLeft,
      textRenderer: textPaint,
    );
    _game?.addText(msg, (gridRows), gridCols ~/ 2);
  }

  void renderWinMsg() {
    final textPaint = TextPaint(
      style: TextStyle(
        color: const Color.fromARGB(255, 255, 255, 255),
        fontSize: (tileSize - 3).toDouble(),
      ),
    );
    TextComponent msg = TextComponent(
      text: "You win!",
      position: Vector2(
        ((gridCols ~/ 2) * tileSize).toDouble(),
        ((gridRows - 0.2) * tileSize).toDouble(),
      ),
      anchor: Anchor.topLeft,
      textRenderer: textPaint,
    );
    _game?.addText(msg, (gridRows), gridCols ~/ 2);
  }

  void renderLoseMsg(int winner) {
    final textPaint = TextPaint(
      style: TextStyle(
        color: const Color.fromARGB(255, 255, 255, 255),
        fontSize: (tileSize - 3).toDouble(),
      ),
    );
    TextComponent msg = TextComponent(
      text: "Player $winner wins!",
      position: Vector2(
        ((gridCols ~/ 2) * tileSize).toDouble(),
        ((gridRows - 0.2) * tileSize).toDouble(),
      ),
      anchor: Anchor.topLeft,
      textRenderer: textPaint,
    );
    _game?.addText(msg, (gridRows), gridCols ~/ 2);
  }
}

class BomberGame extends FlameGame with HasKeyboardHandlerComponents {
  final ViewObserver observer;
  final Map<String, Sprite> sprites;
  final Map<String, TextComponent> texts = {};

  late final Completer<void> _readyCompleter;
  Future<void> get done => _readyCompleter.future;

  BomberGame({required this.observer, required this.sprites})
    : super(world: MyWorld()) {
    _readyCompleter = Completer<void>();
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    for (final img in assetImages) {
      sprites[img] = await Sprite.load(img);
    }

    camera.viewport = FixedResolutionViewport(
      resolution: Vector2(
        (gridCols * tileSize).toDouble(),
        ((gridRows + 1) * tileSize).toDouble(),
      ),
    );

    camera.viewfinder.anchor = Anchor.topLeft;

    camera.setBounds(
      Rectangle.fromLTWH(
        0,
        0,
        (gridCols * tileSize).toDouble(),
        (gridRows * tileSize).toDouble(),
      ),
    );

    _readyCompleter.complete();
  }

  void addPlayer(int id, int initrow, int initCol, Sprite s) =>
      (world as MyWorld).addPlayer(id, initrow, initCol, s);

  void addText(TextComponent newText, int row, int col) {
    final key = "$row,$col";

    if (!texts.containsKey(key)) {
      texts[key] = newText;
      camera.viewport.add(newText);
    } else {
      texts[key]!.text = newText.text;
    }
  }

  void updatePlayer(
    int id,
    int row,
    int col,
    String dir,
    bool isMoving,
    bool changedDir,
  ) => (world as MyWorld).updatePlayer(id, row, col, dir, isMoving, changedDir);

  void addStaticObject(int row, int col, Sprite s, int p) =>
      (world as MyWorld).addStaticObject(row, col, s, p);

  void addObject(int row, int col, Sprite s, int p, {String key = ""}) =>
      (world as MyWorld).addObject(row, col, s, p, key);

  void updateObject(
    int row,
    int col,
    String obj,
    bool turnNextFrame,
    String key,
  ) => (world as MyWorld).updateObject(row, col, obj, turnNextFrame, key);

  void removePlayer(int id) => (world as MyWorld).removePlayer(id);

  void removeObject(int row, int col, String key) =>
      (world as MyWorld).removeObject(row, col, key);
}

class MyWorld extends World with HasGameReference<BomberGame> {
  final Map<int, PlayerSprite> players = {};
  Map<String, BlockSprite> blocks = {};
  Map<String, StaticBlockSprite> staticBlocks = {};

  @override
  Future<void> onLoad() async {
    game.observer.initGrid();
  }

  void addPlayer(int id, int initRow, int initCol, Sprite s) {
    players[id] = PlayerSprite(
      position: Vector2(initCol.toDouble(), initRow.toDouble()),
      s: s,
    );
    add(players[id]!);
  }

  void addStaticObject(int row, int col, Sprite s, int prio) {
    final key = "$row,$col";
    if (!staticBlocks.containsKey(key)) {
      StaticBlockSprite obj = StaticBlockSprite(
        position: Vector2(
          (col * tileSize).toDouble(),
          (row * tileSize).toDouble(),
        ),
        size: Vector2.all(tileSize.toDouble()),
        sprite: s,
        prio: prio,
      );

      staticBlocks[key] = obj;
      add(obj);
    }
  }

  void addObject(int row, int col, Sprite s, int prio, String key) {
    final objKey = key == "" ? "$row,$col" : key;

    if (blocks.containsKey(objKey)) {
      blocks[objKey]!.removeFromParent();
    }

    final obj = BlockSprite(
      position: Vector2(
        (col * tileSize).toDouble(),
        (row * tileSize).toDouble(),
      ),
      size: Vector2.all(tileSize.toDouble()),
      sprite: s,
      prio: prio,
    );

    blocks[objKey] = obj;
    add(obj);
  }

  void removePlayer(int id) {
    final component = players[id];
    if (component != null) {
      component.removeFromParent();
      players.remove(id);
    }
  }

  void removeObject(int row, int col, String key) {
    final objKey = key == "" ? "$row,$col" : key;
    final component = blocks[objKey];
    if (component != null) {
      component.removeFromParent();
      blocks.remove(objKey);
    }
  }

  void updateObject(
    int row,
    int col,
    String obj,
    bool turnNextFrame,
    String key,
  ) {
    String objKey = key == "" ? "$row,$col" : key;
    BlockSprite blockSprite = blocks[objKey]!;
    int oldFrame = blockSprite.frame;
    int numFrames = animationFrames[obj]!.length;

    if (turnNextFrame) {
      blockSprite.setFrame((oldFrame + 1) % numFrames);
      Sprite newSprite =
          game.sprites[animationFrames[obj]![blockSprite.frame]]!;
      blockSprite.updateSprite(newSprite);
    }
  }

  void updatePlayer(
    int id,
    int row,
    int col,
    String dir,
    bool isMoving,
    bool changedDir,
  ) {
    PlayerSprite player = players[id]!;
    int oldFrame = player.frame;
    int numFrames = playerAnimationFrames[id]![dir]!.length;

    if (!isMoving) {
      player.resetFrame();
      player.resetTicks();
      Sprite newSprite =
          game.sprites[playerAnimationFrames[id]![dir]![player.frame]]!;
      player.updateAttr(row.toDouble(), col.toDouble(), newSprite);
      return;
    }

    if (changedDir) {
      player.resetFrame();
      Sprite newSprite =
          game.sprites[playerAnimationFrames[id]![dir]![player.frame]]!;
      player.updateAttr(row.toDouble(), col.toDouble(), newSprite);
    } else {
      if (player.ticks == 10) {
        player.setFrame(
          (oldFrame + 1) % numFrames == 0 ? 1 : (oldFrame + 1) % numFrames,
        );
        player.resetTicks();
      }
      Sprite newSprite =
          game.sprites[playerAnimationFrames[id]![dir]![player.frame]]!;
      player.updateAttr(row.toDouble(), col.toDouble(), newSprite);
    }
    player.incrTicks();
  }
}

class StaticBlockSprite extends SpriteComponent {
  StaticBlockSprite({
    required Vector2 position,
    required Vector2 size,
    required Sprite sprite,
    required int prio,
  }) : super(position: position, size: size, sprite: sprite, priority: prio);
}

class BlockSprite extends SpriteComponent {
  int _frame = 0;
  BlockSprite({
    required Vector2 position,
    required Vector2 size,
    required Sprite sprite,
    required int prio,
  }) : super(position: position, size: size, sprite: sprite, priority: prio);

  void updateSprite(Sprite s) {
    sprite = s;
  }

  void setFrame(int newFrame) => _frame = newFrame;
  int get frame => _frame;
}

class PlayerSprite extends SpriteComponent
    with KeyboardHandler, HasGameReference<BomberGame> {
  final Set<LogicalKeyboardKey> _keysHeld = {};
  int _frame = 0;
  int _ticks = 0;

  PlayerSprite({required Vector2 position, required Sprite s})
    : super(
        position: position,
        size: Vector2.all(tileSize.toDouble()),
        priority: 10,
        sprite: s,
      );

  void updateAttr(double row, double col, Sprite nextSprite) {
    position = Vector2(col, row);
    sprite = nextSprite;
  }

  void setFrame(int newFrame) => _frame = newFrame;
  void resetFrame() => _frame = 0;
  void incrTicks() => _ticks++;
  void resetTicks() => _ticks = 0;

  int get frame => _frame;
  int get ticks => _ticks;

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is KeyDownEvent) {
      _keysHeld.add(event.logicalKey);

      if (event.logicalKey == LogicalKeyboardKey.space) {
        game.observer.onPlace();
      }
    } else if (event is KeyUpEvent) {
      _keysHeld.remove(event.logicalKey);
    }
    return true;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_keysHeld.contains(LogicalKeyboardKey.arrowUp)) {
      game.observer.onMove("W");
    } else if (_keysHeld.contains(LogicalKeyboardKey.arrowDown)) {
      game.observer.onMove("S");
    } else if (_keysHeld.contains(LogicalKeyboardKey.arrowLeft)) {
      game.observer.onMove("A");
    } else if (_keysHeld.contains(LogicalKeyboardKey.arrowRight)) {
      game.observer.onMove("D");
    }
  }
}
